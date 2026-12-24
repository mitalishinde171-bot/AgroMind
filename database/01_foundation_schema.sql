CREATE DATABASE agromind_db
-- supports multilagual text like marathi
CHARACTER SET utf8mb4
-- provides Unicode-aware, case-insensitive comparisons.
COLLATE utf8mb4_unicode_ci;

USE agromind_db;

SHOW TABLES;


USE agromind_db;

-- 1. USERS
CREATE TABLE users (
    user_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE,
    phone VARCHAR(15) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role ENUM('FARMER', 'ADMIN') NOT NULL DEFAULT 'FARMER',
    account_status ENUM('ACTIVE', 'INACTIVE') NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;


-- 2. FARMS
CREATE TABLE farms (
    farm_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    user_id INT UNSIGNED NOT NULL,
    farm_name VARCHAR(120) NOT NULL,
    village VARCHAR(100),
    taluka VARCHAR(100),
    district VARCHAR(100),
    state VARCHAR(100) DEFAULT 'Maharashtra',
    pincode VARCHAR(10),
    latitude DECIMAL(10, 7),
    longitude DECIMAL(10, 7),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_farms_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE RESTRICT,

    INDEX idx_farms_user (user_id)
) ENGINE=InnoDB;


-- 3. PLOTS
CREATE TABLE plots (
    plot_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    farm_id INT UNSIGNED NOT NULL,
    plot_name VARCHAR(100) NOT NULL,
    area_value DECIMAL(12, 3) NOT NULL,
    area_unit ENUM('ACRE', 'HECTARE', 'SQ_METRE') NOT NULL,
    area_sqm DECIMAL(14, 3) NOT NULL,
    terrain_type VARCHAR(50),
    road_access ENUM('NONE', 'TWO_WHEELER', 'FOUR_WHEELER', 'TRACTOR') 
        DEFAULT 'NONE',
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_plots_farm
        FOREIGN KEY (farm_id)
        REFERENCES farms(farm_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_plot_area
        CHECK (area_value > 0 AND area_sqm > 0),

    INDEX idx_plots_farm (farm_id)
) ENGINE=InnoDB;


-- 4. PLOT_RELATIONSHIPS
CREATE TABLE plot_relationships (
    relationship_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    plot_id INT UNSIGNED NOT NULL,
    related_plot_id INT UNSIGNED NOT NULL,
    relationship_type ENUM(
        'ADJACENT',
        'SHARES_BOUNDARY',
        'WATER_FLOW_TO',
        'NEARBY'
    ) NOT NULL,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_relationship_plot
        FOREIGN KEY (plot_id)
        REFERENCES plots(plot_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_relationship_related_plot
        FOREIGN KEY (related_plot_id)
        REFERENCES plots(plot_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_different_plots
        CHECK (plot_id <> related_plot_id),

    CONSTRAINT uq_plot_relationship
        UNIQUE (plot_id, related_plot_id, relationship_type),

    INDEX idx_relationship_related (related_plot_id)
) ENGINE=InnoDB;


-- 5. PLOT_ZONES
CREATE TABLE plot_zones (
    zone_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    plot_id INT UNSIGNED NOT NULL,
    zone_name VARCHAR(100) NOT NULL,
    area_value DECIMAL(12, 3) NOT NULL,
    area_unit ENUM('ACRE', 'HECTARE', 'SQ_METRE') NOT NULL,
    area_sqm DECIMAL(14, 3) NOT NULL,
    location_description TEXT,
    is_default BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_zones_plot
        FOREIGN KEY (plot_id)
        REFERENCES plots(plot_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_zone_area
        CHECK (area_value > 0 AND area_sqm > 0),

    CONSTRAINT uq_plot_zone_name
        UNIQUE (plot_id, zone_name),

    INDEX idx_zones_plot (plot_id)
) ENGINE=InnoDB;

USE agromind_db;

SHOW TABLES;
USE agromind_db;

DESCRIBE users;
DESCRIBE farms;
DESCRIBE plots;
DESCRIBE plot_relationships;
DESCRIBE plot_zones;

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    REFERENCED_TABLE_NAME,
    REFERENCED_COLUMN_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'agromind_db'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME;

USE agromind_db;

INSERT INTO users
(full_name, email, phone, password_hash)
VALUES
('Test Farmer', 'testfarmer@agromind.local',
 '9000000001', 'dummy_hash_for_testing');

INSERT INTO farms
(user_id, farm_name, village, taluka, district)
VALUES
(1, 'Test Farm', 'Test Village', 'Test Taluka', 'Pune');

INSERT INTO plots
(farm_id, plot_name, area_value, area_unit, area_sqm)
VALUES
(1, 'Plot A', 2.000, 'ACRE', 8093.712);

INSERT INTO plot_zones
(plot_id, zone_name, area_value, area_unit, area_sqm, is_default)
VALUES
(1, 'Entire Plot', 2.000, 'ACRE', 8093.712, TRUE);

SELECT
    u.full_name,
    f.farm_name,
    p.plot_name,
    z.zone_name,
    z.area_sqm
FROM users u
JOIN farms f ON u.user_id = f.user_id
JOIN plots p ON f.farm_id = p.farm_id
JOIN plot_zones z ON p.plot_id = z.plot_id;

