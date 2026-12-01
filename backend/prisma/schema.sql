-- Schéma SQL du Bestiaire Animaux — compatible MySQL/MariaDB (o2switch)
-- À importer directement via phpMyAdmin si tu ne peux pas lancer les
-- migrations Prisma en shell sur l'hébergement mutualisé.
--
-- Ordre important : Species et User d'abord (pas de dépendances),
-- puis Capture et Friendship (qui référencent les deux premières).

CREATE TABLE IF NOT EXISTS `Species` (
  `id` INT NOT NULL,
  `name` VARCHAR(255) NOT NULL,
  `scientificName` VARCHAR(255) NOT NULL,
  `category` VARCHAR(50) NOT NULL,
  `habitat` VARCHAR(255) NOT NULL,
  `country` VARCHAR(10) NOT NULL,
  `photoUrl` TEXT NULL,
  `observationsCount` INT NOT NULL DEFAULT 0,
  `wikipediaUrl` TEXT NULL,
  `description` TEXT NULL,
  PRIMARY KEY (`id`),
  INDEX `idx_species_country` (`country`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `User` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `email` VARCHAR(255) NOT NULL,
  `password` VARCHAR(255) NOT NULL,
  `username` VARCHAR(255) NOT NULL,
  `bio` TEXT NOT NULL,
  `avatarUrl` TEXT NULL,
  `country` VARCHAR(10) NULL,
  `language` VARCHAR(5) NOT NULL DEFAULT 'fr',
  `friendCode` VARCHAR(50) NOT NULL,
  `createdAt` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_user_email` (`email`),
  UNIQUE KEY `uniq_user_friendCode` (`friendCode`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Si la table User existe déjà sans la colonne language (langue des noms d'animaux) :
-- ALTER TABLE `User` ADD COLUMN `language` VARCHAR(5) NOT NULL DEFAULT 'fr';

-- Si la table User existe déjà sans la colonne country :
-- ALTER TABLE `User` ADD COLUMN `country` VARCHAR(10) NULL;

CREATE TABLE IF NOT EXISTS `Capture` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `userId` INT NOT NULL,
  `speciesId` INT NOT NULL,
  `photoData` LONGBLOB NULL,
  `photoMimeType` VARCHAR(50) NULL,
  `capturedAt` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_capture_user_species` (`userId`, `speciesId`),
  CONSTRAINT `fk_capture_user` FOREIGN KEY (`userId`) REFERENCES `User` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_capture_species` FOREIGN KEY (`speciesId`) REFERENCES `Species` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Si la table Capture existe déjà avec l'ancienne colonne photoUrl :
-- ALTER TABLE `Capture` DROP COLUMN `photoUrl`;
-- ALTER TABLE `Capture` ADD COLUMN `photoData` LONGBLOB NULL;
-- ALTER TABLE `Capture` ADD COLUMN `photoMimeType` VARCHAR(50) NULL;

-- Appartenance d'une espèce au catalogue d'un pays (une espèce peut être dans plusieurs pays).
CREATE TABLE IF NOT EXISTS `SpeciesCountry` (
  `speciesId` INT NOT NULL,
  `country` VARCHAR(10) NOT NULL,
  `observationsCount` INT NOT NULL DEFAULT 0,
  PRIMARY KEY (`speciesId`, `country`),
  INDEX `idx_speciescountry_country` (`country`, `observationsCount`),
  CONSTRAINT `fk_speciescountry_species` FOREIGN KEY (`speciesId`) REFERENCES `Species` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Si Species contient déjà des données (ancien schéma à un seul pays), à lancer une fois :
-- INSERT IGNORE INTO `SpeciesCountry` (`speciesId`, `country`, `observationsCount`)
--   SELECT `id`, `country`, `observationsCount` FROM `Species` WHERE `country` <> 'XX';

-- Photo de profil (BLOB), séparée de User pour ne pas la charger à chaque lecture.
CREATE TABLE IF NOT EXISTS `UserAvatar` (
  `userId` INT NOT NULL,
  `data` LONGBLOB NOT NULL,
  `mimeType` VARCHAR(50) NOT NULL,
  `updatedAt` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (`userId`),
  CONSTRAINT `fk_avatar_user` FOREIGN KEY (`userId`) REFERENCES `User` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS `Friendship` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `userId` INT NOT NULL,
  `friendId` INT NOT NULL,
  `createdAt` DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_friendship_user_friend` (`userId`, `friendId`),
  CONSTRAINT `fk_friendship_user` FOREIGN KEY (`userId`) REFERENCES `User` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_friendship_friend` FOREIGN KEY (`friendId`) REFERENCES `User` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Noms d'espèces dans une langue (remplis à la demande depuis iNaturalist).
-- Pas de clé étrangère : on y met aussi des taxons hors catalogue (suggestions d'identification).
CREATE TABLE IF NOT EXISTS `SpeciesName` (
  `speciesId` INT NOT NULL,
  `locale` VARCHAR(5) NOT NULL,
  `name` VARCHAR(255) NOT NULL,
  PRIMARY KEY (`speciesId`, `locale`),
  INDEX `idx_speciesname_locale_name` (`locale`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
