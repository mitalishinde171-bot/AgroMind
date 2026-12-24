
USE agromind_db;

-- ==========================================
-- 1. CROPS
-- Master catalogue of agricultural crops
-- ==========================================

CREATE TABLE crops (
    crop_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    crop_name VARCHAR(100) NOT NULL,
    scientific_name VARCHAR(150),
    
    category ENUM(
        'CEREAL',
        'PULSE',
        'OILSEED',
        'VEGETABLE',
        'FRUIT',
        'SPICE',
        'CASH_CROP',
        'FODDER',
        'OTHER'
    ) NOT NULL DEFAULT 'OTHER',

    description TEXT,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT uq_crop_name
        UNIQUE (crop_name)

) ENGINE=InnoDB;


-- ==========================================
-- 2. CROP_CYCLES
-- Actual cultivation records
-- ==========================================

CREATE TABLE crop_cycles (
    crop_cycle_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    plot_id INT UNSIGNED NOT NULL,
    crop_id INT UNSIGNED NOT NULL,

    cycle_type ENUM('PLANTING', 'RATOON')
        NOT NULL DEFAULT 'PLANTING',

    ratoon_parent_cycle_id INT UNSIGNED NULL,
    ratoon_number SMALLINT UNSIGNED NULL,

    start_date DATE NOT NULL,
    expected_harvest_date DATE,
    actual_end_date DATE,

    status ENUM(
        'PLANNED',
        'ACTIVE',
        'COMPLETED',
        'CANCELLED'
    ) NOT NULL DEFAULT 'PLANNED',

    notes TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    -- Connect crop cycle to a plot
    CONSTRAINT fk_crop_cycles_plot
        FOREIGN KEY (plot_id)
        REFERENCES plots(plot_id)
        ON DELETE RESTRICT,

    -- Connect crop cycle to crop catalogue
    CONSTRAINT fk_crop_cycles_crop
        FOREIGN KEY (crop_id)
        REFERENCES crops(crop_id)
        ON DELETE RESTRICT,

    -- Ratoon must refer to the same crop and plot
    CONSTRAINT uq_crop_cycle_identity
        UNIQUE (crop_cycle_id, plot_id, crop_id),

    CONSTRAINT fk_ratoon_parent
        FOREIGN KEY (
            ratoon_parent_cycle_id,
            plot_id,
            crop_id
        )
        REFERENCES crop_cycles (
            crop_cycle_id,
            plot_id,
            crop_id
        )
        ON DELETE RESTRICT,

    -- Prevent invalid ratoon information
    CONSTRAINT chk_ratoon_details
        CHECK (
            (
                cycle_type = 'PLANTING'
                AND ratoon_parent_cycle_id IS NULL
                AND ratoon_number IS NULL
            )
            OR
            (
                cycle_type = 'RATOON'
                AND ratoon_parent_cycle_id IS NOT NULL
                AND ratoon_number IS NOT NULL
                AND ratoon_number > 0
            )
        ),

   

    -- Validate cultivation dates
    CONSTRAINT chk_expected_harvest_date
        CHECK (
            expected_harvest_date IS NULL
            OR expected_harvest_date >= start_date
        ),

    CONSTRAINT chk_actual_end_date
        CHECK (
            actual_end_date IS NULL
            OR actual_end_date >= start_date
        ),

    CONSTRAINT chk_completed_cycle
        CHECK (
            status <> 'COMPLETED'
            OR actual_end_date IS NOT NULL
        ),

    -- One ratoon number per original planting cycle
    CONSTRAINT uq_ratoon_sequence
        UNIQUE (ratoon_parent_cycle_id, ratoon_number),

    INDEX idx_crop_cycles_plot_status (plot_id, status),
    INDEX idx_crop_cycles_crop (crop_id)

) ENGINE=InnoDB;

SHOW TABLES;

DESCRIBE crops;
DESCRIBE crop_cycles;

SHOW CREATE TABLE crop_cycles;

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    TABLE_NAME
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'agromind_db'
  AND TABLE_NAME = 'crop_cycles'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;

USE agromind_db;

SELECT plot_id, plot_name
FROM plots;

SELECT crop_id, crop_name
FROM crops;

USE agromind_db;

INSERT INTO crops
(crop_name, scientific_name, category, description)
VALUES
('Sugarcane', 'Saccharum officinarum', 'CASH_CROP',
 'Commercial crop used for sugar production'),

('Maize', 'Zea mays', 'CEREAL',
 'Cereal crop that can also be used as animal fodder'),

('Turmeric', 'Curcuma longa', 'SPICE',
 'Rhizome crop commonly cultivated in Maharashtra'),

('Garlic', 'Allium sativum', 'VEGETABLE',
 'Bulb crop used as a spice and vegetable');

SELECT crop_id, crop_name, category
FROM crops;

INSERT INTO crop_cycles
(
    plot_id,
    crop_id,
    cycle_type,
    start_date,
    expected_harvest_date,
    actual_end_date,
    status,
    notes
)
VALUES
(
    1,
    1,
    'PLANTING',
    '2026-01-01',
    '2026-10-01',
    '2026-10-05',
    'COMPLETED',
    'Test initial sugarcane planting cycle'
);

SELECT
    cc.crop_cycle_id,
    p.plot_name,
    c.crop_name,
    cc.cycle_type,
    cc.start_date,
    cc.actual_end_date,
    cc.status
FROM crop_cycles cc
JOIN plots p ON cc.plot_id = p.plot_id
JOIN crops c ON cc.crop_id = c.crop_id;

INSERT INTO crop_cycles
(
    plot_id,
    crop_id,
    cycle_type,
    ratoon_parent_cycle_id,
    ratoon_number,
    start_date,
    expected_harvest_date,
    status,
    notes
)
VALUES
(
    1,
    1,
    'RATOON',
    1,
    1,
    '2026-10-06',
    '2027-07-01',
    'ACTIVE',
    'Test first sugarcane ratoon'
);

SELECT
    current_cycle.crop_cycle_id,
    crop.crop_name,
    current_cycle.cycle_type,
    current_cycle.ratoon_number,
    parent.crop_cycle_id AS parent_cycle_id,
    parent.cycle_type AS parent_cycle_type,
    current_cycle.status
FROM crop_cycles current_cycle
JOIN crops crop
    ON current_cycle.crop_id = crop.crop_id
LEFT JOIN crop_cycles parent
    ON current_cycle.ratoon_parent_cycle_id = parent.crop_cycle_id;
    
INSERT INTO crop_cycles
(
    plot_id,
    crop_id,
    cycle_type,
    ratoon_parent_cycle_id,
    ratoon_number,
    start_date,
    status
)
VALUES
(
    1,
    1,
    'RATOON',
    999,
    2,
    '2027-07-02',
    'ACTIVE'
);

INSERT INTO crop_cycles
(
    plot_id,
    crop_id,
    cycle_type,
    ratoon_parent_cycle_id,
    ratoon_number,
    start_date,
    status
)
VALUES
(
    1,
    1,
    'RATOON',
    NULL,
    NULL,
    '2027-07-02',
    'ACTIVE'
);

INSERT INTO crop_cycles
(
    plot_id,
    crop_id,
    cycle_type,
    ratoon_parent_cycle_id,
    ratoon_number,
    start_date,
    status
)
VALUES
(
    1,
    1,
    'RATOON',
    1,
    1,
    '2027-07-02',
    'ACTIVE'
);


CREATE TABLE IF NOT EXISTS crop_planting_arrangements (
    arrangement_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    arrangement_code VARCHAR(40) NOT NULL UNIQUE,
    arrangement_name VARCHAR(100) NOT NULL,
    description TEXT,

    is_active BOOLEAN NOT NULL DEFAULT TRUE,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP
);

INSERT IGNORE INTO crop_planting_arrangements
(arrangement_code, arrangement_name, description)
VALUES
('RAISED_BED', 'Raised Bed', 'Crop planted on raised soil beds.'),
('FLAT_SURFACE', 'Flat Surface', 'Crop planted on level ground.'),
('SIDE_OF_BED', 'Side of Bed', 'Crop planted along the sides of beds.'),
('BETWEEN_BEDS', 'Between Beds', 'Crop planted in spaces between beds.'),
('BORDER', 'Border Planting', 'Crop planted around plot boundaries.'),
('SELECTED_SPOTS', 'Selected Spots', 'Crop planted at selected positions.'),
('OTHER', 'Other', 'Any arrangement not listed above.');

SELECT * FROM crop_planting_arrangements;


CREATE TABLE IF NOT EXISTS cultivation_groups (
    group_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    zone_id INT UNSIGNED NOT NULL,

    group_name VARCHAR(100) NOT NULL,

    group_type ENUM(
        'SOLE',
        'MIXED',
        'INTERCROPPING',
        'COMPANION',
        'BORDER'
    ) NOT NULL,

    start_date DATE NOT NULL,
    end_date DATE,

    notes TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_cultivation_group_zone
        FOREIGN KEY (zone_id)
        REFERENCES plot_zones(zone_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_group_dates
        CHECK (end_date IS NULL OR end_date >= start_date),

    INDEX idx_cultivation_group_zone (zone_id)
);


CREATE TABLE IF NOT EXISTS cultivation_group_members (
    member_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    group_id INT UNSIGNED NOT NULL,
    crop_cycle_id INT UNSIGNED NOT NULL,

    member_role ENUM(
        'MAIN_CROP',
        'INTERCROP',
        'COMPANION_CROP',
        'BORDER_CROP',
        'SECONDARY_CROP'
    ) NOT NULL,

    arrangement_id INT UNSIGNED NOT NULL,

    location_description VARCHAR(255),

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_group_member_group
        FOREIGN KEY (group_id)
        REFERENCES cultivation_groups(group_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_group_member_cycle
        FOREIGN KEY (crop_cycle_id)
        REFERENCES crop_cycles(crop_cycle_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_group_member_arrangement
        FOREIGN KEY (arrangement_id)
        REFERENCES crop_planting_arrangements(arrangement_id)
        ON DELETE RESTRICT,

    CONSTRAINT uq_group_crop_cycle
        UNIQUE (group_id, crop_cycle_id),

    INDEX idx_group_member_cycle (crop_cycle_id)
);

SHOW TABLES LIKE 'cultivation%';

DESCRIBE cultivation_groups;
DESCRIBE cultivation_group_members;


CREATE TABLE IF NOT EXISTS crop_cycle_successions (
    succession_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    zone_id INT UNSIGNED NOT NULL,

    previous_cycle_id INT UNSIGNED NOT NULL,
    next_cycle_id INT UNSIGNED NOT NULL,

    succession_type ENUM(
        'CROP_ROTATION',
        'SEQUENTIAL_CROPPING'
    ) NOT NULL DEFAULT 'CROP_ROTATION',

    transition_date DATE,
    notes TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_succession_zone
        FOREIGN KEY (zone_id)
        REFERENCES plot_zones(zone_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_succession_previous
        FOREIGN KEY (previous_cycle_id)
        REFERENCES crop_cycles(crop_cycle_id)
        ON DELETE RESTRICT,

    CONSTRAINT fk_succession_next
        FOREIGN KEY (next_cycle_id)
        REFERENCES crop_cycles(crop_cycle_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_different_cycles
        CHECK (previous_cycle_id <> next_cycle_id),

    CONSTRAINT uq_crop_succession
        UNIQUE (zone_id, previous_cycle_id, next_cycle_id),

    INDEX idx_succession_next (next_cycle_id)
);



CREATE TABLE IF NOT EXISTS crop_harvests (
    harvest_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,

    crop_cycle_id INT UNSIGNED NOT NULL,

    harvest_date DATE NOT NULL,

    quantity DECIMAL(12,2) NOT NULL,
    quantity_unit ENUM(
        'KG',
        'QUINTAL',
        'TONNE',
        'DOZEN',
        'BUNDLE',
        'OTHER'
    ) NOT NULL,

    quality_grade VARCHAR(50),
    selling_price_per_unit DECIMAL(12,2),
    total_revenue DECIMAL(14,2),

    notes TEXT,

    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_harvest_crop_cycle
        FOREIGN KEY (crop_cycle_id)
        REFERENCES crop_cycles(crop_cycle_id)
        ON DELETE RESTRICT,

    CONSTRAINT chk_harvest_quantity
        CHECK (quantity > 0),

    CONSTRAINT chk_harvest_selling_price
        CHECK (selling_price_per_unit IS NULL OR selling_price_per_unit >= 0),

    CONSTRAINT chk_harvest_revenue
        CHECK (total_revenue IS NULL OR total_revenue >= 0),

    INDEX idx_harvest_crop_cycle (crop_cycle_id),
    INDEX idx_harvest_date (harvest_date)
);


SHOW TABLES LIKE 'crop_cycle_successions';
SHOW TABLES LIKE 'crop_harvests';

DESCRIBE crop_cycle_successions;
DESCRIBE crop_harvests;
