-- phpMyAdmin SQL Dump
-- version 5.2.0
-- https://www.phpmyadmin.net/
--
-- Host: localhost:3306
-- Generation Time: Jul 15, 2026 at 06:49 AM
-- Server version: 8.0.30
-- PHP Version: 8.2.29

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `fuelcompass_db`
--

-- --------------------------------------------------------

--
-- Table structure for table `history`
--

CREATE TABLE `history` (
  `history_id` int NOT NULL,
  `user_id` int NOT NULL,
  `prediksi_id` int NOT NULL,
  `hasil_lr` double NOT NULL,
  `hasil_dc` double NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `history`
--

INSERT INTO `history` (`history_id`, `user_id`, `prediksi_id`, `hasil_lr`, `hasil_dc`, `created_at`) VALUES
(3, 4, 3, 6.932811921253062, 7.306564110223449, '2026-06-10 05:32:11'),
(8, 5, 8, 4.117420041810163, 4.2442020262827995, '2026-06-28 17:15:36'),
(9, 6, 9, 7.850654645217914, 7.817197452229295, '2026-06-28 17:28:17'),
(10, 4, 10, 5.42, 5.68, '2026-06-28 17:43:48'),
(11, 6, 11, 4.29, 4.57, '2026-06-28 18:11:43'),
(12, 6, 12, 4.29, 4.57, '2026-06-28 18:12:17'),
(13, 3, 13, 5.62, 5.91, '2026-06-28 18:19:40'),
(14, 4, 14, 4.56, 4.82, '2026-06-29 16:50:36'),
(15, 8, 15, 5.15, 5.3, '2026-07-03 19:26:02'),
(16, 4, 16, 5.19, 5.3, '2026-07-14 18:52:09');

-- --------------------------------------------------------

--
-- Table structure for table `prediksi`
--

CREATE TABLE `prediksi` (
  `prediksi_id` int NOT NULL,
  `nama_mobil` varchar(50) NOT NULL,
  `mass` double NOT NULL,
  `engine_capacity` double NOT NULL,
  `engine_power` double NOT NULL,
  `co2_emission` double NOT NULL,
  `fuel_type` varchar(20) NOT NULL,
  `vehicle_class` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `prediksi`
--

INSERT INTO `prediksi` (`prediksi_id`, `nama_mobil`, `mass`, `engine_capacity`, `engine_power`, `co2_emission`, `fuel_type`, `vehicle_class`) VALUES
(3, 'Toyota Fortuner Diesel 2020', 1930, 2393, 110, 192, 'DIESEL', 2),
(8, 'Brio 1', 930, 1200, 90, 112, 'BENSIN', 1),
(9, 'Pajero 1', 1935, 2400, 181, 210, 'DIESEL', 2),
(10, 'Toyota Camri', 1610, 2500, 178, 150, 'BENSIN', 1),
(11, 'Suzuki Ertiga', 1150, 1500, 77, 120, 'BENSIN', 2),
(12, 'Suzuki Ertiga', 1150, 1500, 77, 120, 'BENSIN', 2),
(13, 'Daihatsu Gran Max', 2000, 1500, 71, 160, 'BENSIN', 3),
(14, 'Honda HRV', 1280, 1500, 89, 127, 'BENSIN', 2),
(15, 'Mitsubishi Xpander Ultimate', 1250, 1499, 104, 140, 'BENSIN', 2),
(16, 'Honda Civic RS 2024', 1300, 1498, 131, 140, 'DIESEL', 1);

-- --------------------------------------------------------

--
-- Table structure for table `user`
--

CREATE TABLE `user` (
  `user_id` int NOT NULL,
  `nama` varchar(50) NOT NULL,
  `email` varchar(50) NOT NULL,
  `password` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data for table `user`
--

INSERT INTO `user` (`user_id`, `nama`, `email`, `password`, `created_at`) VALUES
(3, 'Yola Pebri Yeni', 'yola123@gmail.com', 'scrypt:32768:8:1$Y795s81M3LAC7KWB$bb929a1f92150ceff3054a9281e997b1f198189ee08f8148eac62b246bc3ccde1c6d4bcd271aebc7e5e89c65b3025917bdc1c694736911c3793a34aacefc6c81', '2026-06-10 03:45:55'),
(4, 'Intan Ramadani', 'intanr123@gmail.com', 'scrypt:32768:8:1$SgIHWASjLitZSOuI$a43513e93263fc574dc908167e4c10de987c817d69c821688b2a20c868563a748167ad0962ae8b8c86050b4f2472b197b909f07ec0d453423ebf2598afc5c17e', '2026-06-10 05:01:46'),
(5, 'Rizki Ramadhan', 'rizki123@gmail.com', 'scrypt:32768:8:1$upOwOskWNgaHr5Ns$98917d6e752af7c47bd2fe07389e1e9c1a1a8371d35928c56cf7cc60db1961dd3fec1f78356e168ab3114276809d5d6e1b807f27f9fa21c6553d3b147d9a71e9', '2026-06-24 21:00:10'),
(6, 'Maharani Edyani', 'rani123@gmail.com', 'scrypt:32768:8:1$dkFfab3R0lyiYbu7$fa51eab78aa23529fbc58111da7306114a3ece99edb1ddd53814bb5528639ebf302e1a07da9fc5c966f07b679b75c38ffc3f72c78021cf60c155d3f57a4c9def', '2026-06-25 06:41:26'),
(7, 'Avriel Khairunnisa', 'avriel123@gmail.com', 'scrypt:32768:8:1$29P249Pn24CJMYiD$0252ea3ee63ca41aea10899e145d5a6116879695ccac91e422fbfc586ab07e68b8f7c6d3d89fe236e7043d5c63b5f0568e8933816dc39f149931fc468d1d33ff', '2026-06-25 07:19:14'),
(8, 'Elsi', 'elsi123@gmail.com', 'scrypt:32768:8:1$oN1NeWb7EYLfoOjx$d957de6779928f772fe0161da4443c093843ea4368858b1c21c755316452f1f7d983b6cc3a531b45d97b560b67b978727331a15686820d1cde7836b97d3e516e', '2026-07-03 19:21:15'),
(9, 'Ediyon Joni', 'ediyon123@gmail.com', 'scrypt:32768:8:1$IdHBYTGy5efrkV1e$cccf4f63a372e429679ff37a0d1da7ed8fc9712738c88843d4aad9853cde52937c9ee5daf6913dc00670e708706600b8437849a8a3fdacad23f4182665ba9b6e', '2026-07-14 19:18:26');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `history`
--
ALTER TABLE `history`
  ADD PRIMARY KEY (`history_id`),
  ADD KEY `user_id` (`user_id`),
  ADD KEY `prediksi_id` (`prediksi_id`);

--
-- Indexes for table `prediksi`
--
ALTER TABLE `prediksi`
  ADD PRIMARY KEY (`prediksi_id`);

--
-- Indexes for table `user`
--
ALTER TABLE `user`
  ADD PRIMARY KEY (`user_id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `history`
--
ALTER TABLE `history`
  MODIFY `history_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- AUTO_INCREMENT for table `prediksi`
--
ALTER TABLE `prediksi`
  MODIFY `prediksi_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=18;

--
-- AUTO_INCREMENT for table `user`
--
ALTER TABLE `user`
  MODIFY `user_id` int NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=10;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `history`
--
ALTER TABLE `history`
  ADD CONSTRAINT `history_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user` (`user_id`) ON DELETE CASCADE,
  ADD CONSTRAINT `history_ibfk_2` FOREIGN KEY (`prediksi_id`) REFERENCES `prediksi` (`prediksi_id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
