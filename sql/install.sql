CREATE TABLE IF NOT EXISTS `fn_logs` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `created_at` DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    `resource` VARCHAR(64) NOT NULL,
    `channel` VARCHAR(16) NOT NULL,
    `event` VARCHAR(64) NOT NULL,
    `server_id` INT UNSIGNED NULL DEFAULT NULL,
    `char_id` VARCHAR(64) NULL DEFAULT NULL,
    `char_name` VARCHAR(128) NULL DEFAULT NULL,
    `license` VARCHAR(64) NULL DEFAULT NULL,
    `x` DECIMAL(8,2) NULL DEFAULT NULL,
    `y` DECIMAL(8,2) NULL DEFAULT NULL,
    `z` DECIMAL(8,2) NULL DEFAULT NULL,
    `data` JSON NULL DEFAULT NULL,
    PRIMARY KEY (`id`),
    KEY `idx_fn_logs_event` (`event`, `created_at`),
    KEY `idx_fn_logs_char` (`char_id`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `fn_society` (
    `name` VARCHAR(80) NOT NULL,
    `money` BIGINT NOT NULL DEFAULT 0,
    `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    PRIMARY KEY (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `fn_bridge_groups` (
    `kind` VARCHAR(8) NOT NULL,
    `name` VARCHAR(50) NOT NULL,
    `data` LONGTEXT NULL,
    PRIMARY KEY (`kind`, `name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `fn_bridge_nonces` (
    `nonce` VARCHAR(64) NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`nonce`),
    KEY `created_at` (`created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `fn_companion_actions` (
    `id` BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    `request_id` VARCHAR(64) NOT NULL,
    `char_id` VARCHAR(64) NOT NULL,
    `action` VARCHAR(64) NOT NULL,
    `amount` BIGINT NULL DEFAULT NULL,
    `status` VARCHAR(16) NOT NULL,
    `result` VARCHAR(64) NULL DEFAULT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`id`),
    UNIQUE KEY `request_id` (`request_id`),
    KEY `char_action` (`char_id`, `action`, `created_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS `fn_vehicle_holds` (
    `plate` VARCHAR(16) NOT NULL,
    `license` VARCHAR(64) NOT NULL,
    `left_min` INT NOT NULL,
    `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (`plate`),
    KEY `license` (`license`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
