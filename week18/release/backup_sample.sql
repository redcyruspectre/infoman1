-- Sanitized portable logical backup generated from week17/release/ fictional seed (vetclinic_f5_source)
-- Source-specific DEFINER clauses stripped; views re-applied via week17/release/views.sql on target.

-- MySQL dump 10.13  Distrib 9.7.2, for Win64 (x86_64)
--
-- Host: 127.0.0.1    Database: vetclinic_f5_source
-- ------------------------------------------------------
-- Server version	9.7.2

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Table structure for table `appointment`
--

DROP TABLE IF EXISTS `appointment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `appointment` (
  `appointment_id` int NOT NULL AUTO_INCREMENT,
  `pet_id` int NOT NULL,
  `vet_id` int NOT NULL,
  `appointment_date` datetime NOT NULL,
  `reason_for_visit` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `consultation_fee` decimal(8,2) NOT NULL DEFAULT '500.00',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'SCHEDULED',
  PRIMARY KEY (`appointment_id`),
  KEY `fk_appointment_pet` (`pet_id`),
  KEY `fk_appointment_vet` (`vet_id`),
  CONSTRAINT `fk_appointment_pet` FOREIGN KEY (`pet_id`) REFERENCES `pet` (`pet_id`),
  CONSTRAINT `fk_appointment_vet` FOREIGN KEY (`vet_id`) REFERENCES `veterinarian` (`vet_id`),
  CONSTRAINT `chk_appointment_fee` CHECK ((`consultation_fee` >= 0.00)),
  CONSTRAINT `chk_appointment_status` CHECK ((`status` in (_cp850'SCHEDULED',_cp850'COMPLETED',_cp850'CANCELLED')))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `appointment`
--

/*!40000 ALTER TABLE `appointment` DISABLE KEYS */;
INSERT INTO `appointment` VALUES (1,1,1,'2026-11-10 09:00:00','Annual physical checkup',500.00,'COMPLETED'),(2,2,3,'2026-11-10 10:30:00','Feline vaccination booster',450.00,'COMPLETED'),(3,3,2,'2026-11-12 14:00:00','Right paw sprain evaluation',750.00,'SCHEDULED'),(4,4,1,'2026-11-13 11:00:00','Dietary and dental examination',500.00,'SCHEDULED'),(5,5,3,'2026-11-14 15:30:00','Skin allergy follow-up',550.00,'SCHEDULED');
/*!40000 ALTER TABLE `appointment` ENABLE KEYS */;

--
-- Table structure for table `owner`
--

DROP TABLE IF EXISTS `owner`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `owner` (
  `owner_id` int NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone_number` varchar(15) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`owner_id`),
  UNIQUE KEY `uq_owner_phone` (`phone_number`),
  UNIQUE KEY `uq_owner_email` (`email`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `owner`
--

/*!40000 ALTER TABLE `owner` DISABLE KEYS */;
INSERT INTO `owner` VALUES (1,'Maria','Santos','09171234501','maria.santos@example.com'),(2,'Carlos','Mendoza','09182345602','carlos.mendoza@example.com'),(3,'Elena','Reyes','09193456703','elena.reyes@example.com'),(4,'Paolo','Villanueva','09204567804','paolo.villanueva@example.com');
/*!40000 ALTER TABLE `owner` ENABLE KEYS */;

--
-- Table structure for table `pet`
--

DROP TABLE IF EXISTS `pet`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `pet` (
  `pet_id` int NOT NULL AUTO_INCREMENT,
  `owner_id` int NOT NULL,
  `pet_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `species` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `age` tinyint unsigned NOT NULL,
  PRIMARY KEY (`pet_id`),
  KEY `fk_pet_owner` (`owner_id`),
  CONSTRAINT `fk_pet_owner` FOREIGN KEY (`owner_id`) REFERENCES `owner` (`owner_id`),
  CONSTRAINT `chk_pet_age` CHECK ((`age` <= 40))
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `pet`
--

/*!40000 ALTER TABLE `pet` DISABLE KEYS */;
INSERT INTO `pet` VALUES (1,1,'Bantay','Dog',5),(2,1,'Muning','Cat',3),(3,2,'Rocky','Dog',2),(4,3,'Snowball','Rabbit',1),(5,4,'Luna','Cat',4);
/*!40000 ALTER TABLE `pet` ENABLE KEYS */;

--
-- Temporary view structure for view `v_appointment_schedule`
--

DROP TABLE IF EXISTS `v_appointment_schedule`;
/*!50001 DROP VIEW IF EXISTS `v_appointment_schedule`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_appointment_schedule` AS SELECT 
 1 AS `appointment_id`,
 1 AS `appointment_date`,
 1 AS `status`,
 1 AS `pet_name`,
 1 AS `species`,
 1 AS `owner_name`,
 1 AS `owner_phone`,
 1 AS `vet_name`,
 1 AS `specialization`,
 1 AS `reason_for_visit`,
 1 AS `consultation_fee`*/;
SET character_set_client = @saved_cs_client;

--
-- Temporary view structure for view `v_vaccine_inventory_usage`
--

DROP TABLE IF EXISTS `v_vaccine_inventory_usage`;
/*!50001 DROP VIEW IF EXISTS `v_vaccine_inventory_usage`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_vaccine_inventory_usage` AS SELECT 
 1 AS `vaccine_id`,
 1 AS `vaccine_name`,
 1 AS `unit_fee`,
 1 AS `doses_available`,
 1 AS `doses_administered`*/;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `vaccination_record`
--

DROP TABLE IF EXISTS `vaccination_record`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vaccination_record` (
  `pet_id` int NOT NULL,
  `vaccine_id` int NOT NULL,
  `vet_id` int NOT NULL,
  `vaccination_date` date NOT NULL,
  `notes` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`pet_id`,`vaccine_id`,`vaccination_date`),
  KEY `fk_vacc_vaccine` (`vaccine_id`),
  KEY `fk_vacc_vet` (`vet_id`),
  CONSTRAINT `fk_vacc_pet` FOREIGN KEY (`pet_id`) REFERENCES `pet` (`pet_id`),
  CONSTRAINT `fk_vacc_vaccine` FOREIGN KEY (`vaccine_id`) REFERENCES `vaccine` (`vaccine_id`),
  CONSTRAINT `fk_vacc_vet` FOREIGN KEY (`vet_id`) REFERENCES `veterinarian` (`vet_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `vaccination_record`
--

/*!40000 ALTER TABLE `vaccination_record` DISABLE KEYS */;
INSERT INTO `vaccination_record` VALUES (1,1,3,'2026-10-05','No adverse reaction observed'),(1,2,3,'2026-10-05','Annual core booster administered'),(2,3,3,'2026-11-10','Booster completed during appointment #2'),(3,1,3,'2026-10-20','Initial rabies immunization');
/*!40000 ALTER TABLE `vaccination_record` ENABLE KEYS */;

--
-- Table structure for table `vaccine`
--

DROP TABLE IF EXISTS `vaccine`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `vaccine` (
  `vaccine_id` int NOT NULL AUTO_INCREMENT,
  `vaccine_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `unit_fee` decimal(8,2) NOT NULL,
  `doses_available` int NOT NULL DEFAULT '0',
  PRIMARY KEY (`vaccine_id`),
  UNIQUE KEY `uq_vaccine_name` (`vaccine_name`),
  CONSTRAINT `chk_vaccine_doses` CHECK ((`doses_available` >= 0)),
  CONSTRAINT `chk_vaccine_fee` CHECK ((`unit_fee` >= 0.00))
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `vaccine`
--

/*!40000 ALTER TABLE `vaccine` DISABLE KEYS */;
INSERT INTO `vaccine` VALUES (1,'Anti-Rabies 1-Year',350.00,25),(2,'5-in-1 DHPPiL (Dog)',650.00,14),(3,'4-in-1 FVRCP (Cat)',600.00,10),(4,'Bordetella Oral',450.00,8);
/*!40000 ALTER TABLE `vaccine` ENABLE KEYS */;

--
-- Table structure for table `veterinarian`
--

DROP TABLE IF EXISTS `veterinarian`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `veterinarian` (
  `vet_id` int NOT NULL AUTO_INCREMENT,
  `first_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_name` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `license_no` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `specialization` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`vet_id`),
  UNIQUE KEY `uq_vet_license` (`license_no`)
) ENGINE=InnoDB AUTO_INCREMENT=4 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `veterinarian`
--

/*!40000 ALTER TABLE `veterinarian` DISABLE KEYS */;
INSERT INTO `veterinarian` VALUES (1,'Hannah','Cruz','PRC-VET-2019-011','Small Animal Internal Medicine'),(2,'Miguel','Bautista','PRC-VET-2020-042','Veterinary Surgery'),(3,'Clara','Navarro','PRC-VET-2021-089','Preventive Care and Immunization');
/*!40000 ALTER TABLE `veterinarian` ENABLE KEYS */;

--
-- Final view structure for view `v_appointment_schedule`
--

/*!50001 DROP VIEW IF EXISTS `v_appointment_schedule`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 SQL SECURITY DEFINER */
/*!50001 VIEW `v_appointment_schedule` AS select `a`.`appointment_id` AS `appointment_id`,`a`.`appointment_date` AS `appointment_date`,`a`.`status` AS `status`,`p`.`pet_name` AS `pet_name`,`p`.`species` AS `species`,concat(`o`.`first_name`,' ',`o`.`last_name`) AS `owner_name`,`o`.`phone_number` AS `owner_phone`,concat('Dr. ',`v`.`first_name`,' ',`v`.`last_name`) AS `vet_name`,`v`.`specialization` AS `specialization`,`a`.`reason_for_visit` AS `reason_for_visit`,`a`.`consultation_fee` AS `consultation_fee` from (((`appointment` `a` join `pet` `p` on((`p`.`pet_id` = `a`.`pet_id`))) join `owner` `o` on((`o`.`owner_id` = `p`.`owner_id`))) join `veterinarian` `v` on((`v`.`vet_id` = `a`.`vet_id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `v_vaccine_inventory_usage`
--

/*!50001 DROP VIEW IF EXISTS `v_vaccine_inventory_usage`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = cp850 */;
/*!50001 SET character_set_results     = cp850 */;
/*!50001 SET collation_connection      = cp850_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 SQL SECURITY DEFINER */
/*!50001 VIEW `v_vaccine_inventory_usage` AS select `vac`.`vaccine_id` AS `vaccine_id`,`vac`.`vaccine_name` AS `vaccine_name`,`vac`.`unit_fee` AS `unit_fee`,`vac`.`doses_available` AS `doses_available`,count(`vr`.`pet_id`) AS `doses_administered` from (`vaccine` `vac` left join `vaccination_record` `vr` on((`vr`.`vaccine_id` = `vac`.`vaccine_id`))) group by `vac`.`vaccine_id`,`vac`.`vaccine_name`,`vac`.`unit_fee`,`vac`.`doses_available` */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-12-11  1:40:03

