import os
import pickle
import numpy as np
import pandas as pd
import mysql.connector
import jwt
import datetime
from flask import Flask, request, jsonify
from functools import wraps
from werkzeug.security import generate_password_hash, check_password_hash

app = Flask(__name__)

# Kunci untuk enkripsi JWT Token
app.config['SECRET_KEY'] = 'FuelCompassSuperSecretKeyTRPL2026'

# STEP 1: LOAD MODEL & ARTIFAK PREPROCESSING DARI KAGGLE
try:
    with open('model_lr.pkl', 'rb') as file:
        model_lr = pickle.load(file)
    with open('model_dt.pkl', 'rb') as file:
        model_dt = pickle.load(file)
    with open('scaler.pkl', 'rb') as file:
        scaler = pickle.load(file)
    with open('label_encoder.pkl', 'rb') as file:
        le = pickle.load(file)
    with open('model_info.txt', 'r') as file:
        model_terbaik = file.read().strip()
    print("[INFO] Semua file model (.pkl) dan info pendukung berhasil dimuat sempurna!")
except Exception as e:
    print(f"[EROR] Gagal memuat komponen model: {str(e)}")

# STEP 2: KONFIGURASI KONEKSI DATABASE MYSQL
def get_db_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",          
        password="",          
        database="fuelcompass_db"
    )

# DECORATOR: GERBANG VALIDASI TOKEN JWT
def token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        token = None
        if 'Authorization' in request.headers:
            auth_header = request.headers['Authorization']
            if auth_header.startswith("Bearer "):
                token = auth_header.split(" ")[1]

        if not token:
            return jsonify({
                "status": "error",
                "message": "Akses ditolak! Token tidak ditemukan atau kamu belum login."
            }), 401

        try:
            data = jwt.decode(token, app.config['SECRET_KEY'], algorithms=["HS256"])
            current_user_id = data['user_id']
        except jwt.ExpiredSignatureError:
            return jsonify({
                "status": "error",
                "message": "Sesi kamu telah berakhir (Token Expired)! Silakan login kembali."
            }), 401
        except jwt.InvalidTokenError:
            return jsonify({
                "status": "error",
                "message": "Token tidak valid atau rusak!"
            }), 401

        return f(current_user_id, *args, **kwargs)
    return decorated


# KELOMPOK API USER (AUTENTIKASI & MANAGEMENT)
# 1. API REGISTER
@app.route('/api/register', methods=['POST'])
def register_user():
    try:
        data = request.get_json()
        nama = data.get('nama')
        email = data.get('email')
        password = data.get('password')

        if not all([nama, email, password]):
            return jsonify({"status": "error", "message": "Gagal registrasi! Nama, email, dan password wajib diisi."}), 400

        nama = str(nama).strip()
        email = str(email).strip().lower()

        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        cursor.execute("SELECT user_id FROM user WHERE email = %s", (email,))
        if cursor.fetchone():
            cursor.close()
            conn.close()
            return jsonify({"status": "error", "message": "Gagal registrasi! Email tersebut sudah terdaftar."}), 400

        hashed_password = generate_password_hash(password)
        cursor.execute("INSERT INTO user (nama, email, password) VALUES (%s, %s, %s)", (nama, email, hashed_password))
        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"status": "success", "message": "Akun berhasil didaftarkan! Silakan lanjut login."}), 201
    except Exception as e:
        return jsonify({"status": "error", "message": f"Terjadi kesalahan sistem saat registrasi: {str(e)}"}), 500

# 2. API LOGIN
@app.route('/api/login', methods=['POST'])
def login_user():
    try:
        data = request.get_json()
        email = data.get('email')
        password = data.get('password')

        if not all([email, password]):
            return jsonify({"status": "error", "message": "Gagal login! Email dan password wajib diisi."}), 400

        email = str(email).strip().lower()
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM user WHERE email = %s", (email,))
        user = cursor.fetchone()
        cursor.close()
        conn.close()

        if not user or not check_password_hash(user['password'], password):
            return jsonify({"status": "error", "message": "Gagal login! Email atau password salah."}), 401

        token = jwt.encode({
            'user_id': user['user_id'],
            'exp': datetime.datetime.utcnow() + datetime.timedelta(days=1)
        }, app.config['SECRET_KEY'], algorithm="HS256")

        created_at = user.get('created_at')
        if isinstance(created_at, datetime.datetime):
            created_at = created_at.isoformat()

        return jsonify({
            "status": "success",
            "message": f"Login berhasil! Selamat datang kembali, {user['nama']}.",
            "token": token,
            "user": {
                "user_id": user['user_id'],
                "nama": user['nama'],
                "email": user['email'],
                "created_at": created_at
            }
        }), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Terjadi kesalahan sistem saat login: {str(e)}"}), 500

# 3. API GET PROFILE USER AKTIF
@app.route('/api/user/profile', methods=['GET'])
@token_required
def get_user_profile(current_user_id):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT user_id, nama, email, created_at FROM user WHERE user_id = %s", (current_user_id,))
        user = cursor.fetchone()
        cursor.close()
        conn.close()

        if not user:
            return jsonify({"status": "error", "message": "Gagal mengambil data! User tidak ditemukan."}), 404

        created_at = user.get('created_at')
        if isinstance(created_at, datetime.datetime):
            created_at = created_at.isoformat()

        user['created_at'] = created_at

        return jsonify({"status": "success", "message": "Data profil berhasil diambil.", "data": user}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Gagal mengambil profil: {str(e)}"}), 500


# KELOMPOK API PREDIKSI & RIWAYAT (SISTEM TOKEN JWT)
# 1. API ENDPOINT PREDIKSI
@app.route('/api/predict', methods=['POST'])
@token_required
def predict_and_store(current_user_id): 
    try:
        data = request.get_json()
        nama_mobil_raw = data.get('nama_mobil')  
        mass_raw = data.get('mass')
        engine_capacity_raw = data.get('engine_capacity')
        engine_power_raw = data.get('engine_power')
        co2_emission_raw = data.get('co2_emission')
        fuel_type_raw = data.get('fuel_type')
        vehicle_class_raw = data.get('vehicle_class')

        fields_to_check = [
            nama_mobil_raw, mass_raw, engine_capacity_raw, 
            engine_power_raw, co2_emission_raw, fuel_type_raw, vehicle_class_raw
        ]
        
        if any(v is None or str(v).strip() == "" for v in fields_to_check):
            return jsonify({"status": "error", "message": "Gagal memproses prediksi! Semua kolom spesifikasi mobil wajib diisi."}), 400

        nama_mobil = str(nama_mobil_raw).strip()
        mass = float(mass_raw)
        engine_capacity = float(engine_capacity_raw)
        engine_power = float(engine_power_raw)
        co2_emission = float(co2_emission_raw)
        fuel_type = str(fuel_type_raw).strip().upper()
        vehicle_class = int(vehicle_class_raw)

        if mass <= 0 or engine_capacity <= 0 or engine_power <= 0 or co2_emission <= 0:
            return jsonify({"status": "error", "message": "Input tidak valid! Nilai spesifikasi teknis mobil harus di atas 0."}), 400

        input_data = {
            'm (kg)': mass,
            'ec (cm3)': engine_capacity,
            'ep (KW)': engine_power,
            'Ewltp (g/km)': co2_emission,
            'Ft': fuel_type,
            'r': vehicle_class
        }
        df_input = pd.DataFrame([input_data])

        try:
            df_input['Ft'] = le.transform(df_input['Ft'])
        except Exception:
            df_input['Ft'] = 0

        df_input_lr = scaler.transform(df_input)
        prediksi_lr = float(model_lr.predict(df_input_lr)[0])
        prediksi_dt = float(model_dt.predict(df_input)[0])

        # Database akan diisi saat user klik "Simpan ke Riwayat" di frontend
        return jsonify({
            "status": "success",
            "message": "Prediksi berhasil dihitung! Klik 'Simpan ke Riwayat' untuk menyimpan.",
            "nama_mobil": nama_mobil,
            "best_model_recommended": model_terbaik,
            "hasil_prediksi": {
                "linear_regression": round(prediksi_lr, 2),
                "decision_tree": round(prediksi_dt, 2)
            }
        }), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Terjadi kegagalan sistem pada internal server backend: {str(e)}"}), 500

# 1.5. API ENDPOINT SIMPAN RIWAYAT (DIPANGGIL DARI FRONTEND SAAT KLIK SIMPAN)
@app.route('/api/history/save', methods=['POST'])
@token_required
def save_history(current_user_id):
    try:
        data = request.get_json()
        
        # Data kendaraan dari frontend
        nama_mobil_raw = data.get('nama_mobil')
        mass_raw = data.get('mass')
        engine_capacity_raw = data.get('engine_capacity')
        engine_power_raw = data.get('engine_power')
        co2_emission_raw = data.get('co2_emission')
        fuel_type_raw = data.get('fuel_type')
        vehicle_class_raw = data.get('vehicle_class')
        
        # Hasil prediksi dari frontend
        hasil_lr_raw = data.get('hasil_linear_regression')
        hasil_dt_raw = data.get('hasil_decision_tree')

        # Validasi
        if any(v is None or str(v).strip() == "" for v in [nama_mobil_raw, mass_raw, engine_capacity_raw, 
               engine_power_raw, co2_emission_raw, fuel_type_raw, vehicle_class_raw, hasil_lr_raw, hasil_dt_raw]):
            return jsonify({"status": "error", "message": "Data riwayat tidak lengkap!"}), 400

        nama_mobil = str(nama_mobil_raw).strip()
        mass = float(mass_raw)
        engine_capacity = float(engine_capacity_raw)
        engine_power = float(engine_power_raw)
        co2_emission = float(co2_emission_raw)
        fuel_type = str(fuel_type_raw).strip().upper()
        vehicle_class = int(vehicle_class_raw)
        hasil_lr = float(hasil_lr_raw)
        hasil_dt = float(hasil_dt_raw)

        # INSERT ke database
        conn = get_db_connection()
        cursor = conn.cursor()

        query_prediksi = """
            INSERT INTO prediksi (nama_mobil, mass, engine_capacity, engine_power, co2_emission, fuel_type, vehicle_class)
            VALUES (%s, %s, %s, %s, %s, %s, %s)
        """
        values_prediksi = (nama_mobil, mass, engine_capacity, engine_power, co2_emission, fuel_type, vehicle_class)
        cursor.execute(query_prediksi, values_prediksi)
        prediksi_id = cursor.lastrowid

        query_history = """
            INSERT INTO history (user_id, prediksi_id, hasil_lr, hasil_dc)
            VALUES (%s, %s, %s, %s)
        """
        values_history = (current_user_id, prediksi_id, hasil_lr, hasil_dt)
        cursor.execute(query_history, values_history)

        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({
            "status": "success",
            "message": "Riwayat prediksi berhasil disimpan!",
            "prediksi_id": prediksi_id
        }), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Gagal menyimpan riwayat: {str(e)}"}), 500

# 2. GET Semua Riwayat Berdasarkan User Aktif
@app.route('/api/history', methods=['GET'])
@token_required
def get_all_history(current_user_id):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT h.history_id, p.nama_mobil, h.hasil_lr, h.hasil_dc, h.created_at
            FROM history h
            INNER JOIN prediksi p ON h.prediksi_id = p.prediksi_id
            WHERE h.user_id = %s
            ORDER BY h.created_at DESC
        """
        cursor.execute(query, (current_user_id,))
        rows = cursor.fetchall()
        cursor.close()
        conn.close()
        for row in rows:
            row['best_model_recommended'] = model_terbaik
        return jsonify({"status": "success", "message": "Seluruh daftar riwayat berhasil dimuat.", "data": rows}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Gagal memuat riwayat: {str(e)}"}), 500

# 3. GET Detail Spesifikasi Mobil Berdasarkan History ID
@app.route('/api/history/detail/<int:history_id>', methods=['GET'])
@token_required
def get_detail_history(current_user_id, history_id):
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        query = """
            SELECT h.history_id, h.user_id, p.nama_mobil, p.mass, p.engine_capacity, p.engine_power, 
                   p.co2_emission, p.fuel_type, p.vehicle_class, h.hasil_lr, h.hasil_dc, h.created_at
            FROM history h
            INNER JOIN prediksi p ON h.prediksi_id = p.prediksi_id
            WHERE h.history_id = %s
        """
        cursor.execute(query, (history_id,))
        detail_data = cursor.fetchone()
        cursor.close()
        conn.close()

        if not detail_data:
            return jsonify({"status": "error", "message": "Gagal! Detail riwayat tidak ditemukan."}), 404
        detail_data['best_model_recommended'] = model_terbaik
        detail_data['best_model_recommended'] = model_terbaik
        
        if detail_data['user_id'] != current_user_id:
            return jsonify({"status": "error", "message": "Akses ditolak! Kamu tidak berhak melihat riwayat milik user lain."}), 403

        del detail_data['user_id']
        return jsonify({"status": "success", "message": "Detail riwayat spesifikasi berhasil diambil.", "data": detail_data}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Gagal memuat detail riwayat: {str(e)}"}), 500

# 4. DELETE Riwayat
@app.route('/api/history/<int:history_id>', methods=['DELETE'])
@token_required
def delete_history(current_user_id, history_id):
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        query_find = "SELECT user_id, prediksi_id FROM history WHERE history_id = %s"
        cursor.execute(query_find, (history_id,))
        result = cursor.fetchone()

        if not result:
            cursor.close()
            conn.close()
            return jsonify({"status": "error", "message": "Gagal menghapus! Data riwayat tidak ditemukan."}), 404
        
        db_user_id, prediksi_id = result[0], result[1]
        if db_user_id != current_user_id:
            cursor.close()
            conn.close()
            return jsonify({"status": "error", "message": "Akses ditolak! Kamu tidak memiliki hak akses menghapus riwayat ini."}), 403

        cursor.execute("DELETE FROM history WHERE history_id = %s", (history_id,))
        cursor.execute("DELETE FROM prediksi WHERE prediksi_id = %s", (prediksi_id,))
        conn.commit()
        cursor.close()
        conn.close()

        return jsonify({"status": "success", "message": f"Riwayat dengan ID {history_id} berhasil dihapus permanen!"}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": f"Terjadi kesalahan sistem saat menghapus riwayat: {str(e)}"}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)