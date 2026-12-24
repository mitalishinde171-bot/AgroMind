# AgroMind Database Design v1.0

**Project:** AgroMind --- Think Smarter. Farm Better.\
**Status:** Proposed logical design; not yet implemented or tested\
**Database:** MySQL 8\
**Application data access:** Flask + PyMySQL + parameterized SQL\
**Prepared:** 24 December 2026

------------------------------------------------------------------------

## 1. Purpose

This document records the proposed relational database architecture for
AgroMind. It is the design baseline for implementation. A table listed
here is not considered implemented until its SQL has been created and
its constraints have been tested.

The database supports farm management, cultivation history, soil and
irrigation records, farm operations and finance, weather and market
information, machine learning, computer vision, RAG, agentic workflows,
notifications and reports.

## 2. Core design principles

1.  A farmer can manage multiple farms; each farm belongs to one farmer.
2.  A farm contains multiple plots. A plot may be divided into physical
    zones.
3.  Crop catalogue records are separate from actual crop cultivation
    cycles.
4.  Mixed/intercropped arrangements can contain more than two crop
    cycles.
5.  Shared physical land is counted once, not once per crop in the
    arrangement.
6.  Soil laboratory reports are optional. Missing measurements remain
    missing.
7.  Water source, irrigation method and irrigation infrastructure are
    separate concepts.
8.  Planned irrigation and completed irrigation are separate records.
9.  Financial records preserve partial payments and shared expense
    allocations.
10. Actual market prices and model forecasts are stored separately.
11. AI outputs retain model/source information where applicable.
12. Agent actions that change farm records require backend-enforced
    approval.
13. Farmer ownership checks apply to every farm-scoped query and file.
14. Core farm management must continue to work if an external AI API is
    unavailable.

## 3. Naming and data conventions

-   Table names: uppercase plural nouns, for example `USERS`, `FARMS`.
-   Column names: lowercase `snake_case`.
-   Primary keys: `<entity>_id`.
-   Foreign keys: same name as the referenced primary key.
-   Primary key type: `INT UNSIGNED` initially, used consistently.
-   Monetary values: `DECIMAL`, never floating-point types.
-   Measurements: store an explicit unit code. Convert to a common base
    unit before comparisons.
-   Timestamps: use a consistent storage convention (prefer UTC);
    display in `Asia/Kolkata`.
-   Passwords: store password hashes only.
-   Uploaded files: store outside MySQL; store private storage
    metadata/path in MySQL.
-   SQL: use parameterized queries through PyMySQL.

## 4. Entity catalogue

### 4.1 Users, farms and land

  -------------------------------------------------------------------------
  Table                   Purpose                 Main fields
  ----------------------- ----------------------- -------------------------
  `USERS`                 Login accounts          `user_id` PK,
                                                  `full_name`, `email`
                                                  UNIQUE, `password_hash`,
                                                  `phone`, `role`,
                                                  `account_status`,
                                                  `created_at`,
                                                  `updated_at`

  `FARMS`                 Farms managed by a user `farm_id` PK, `farmer_id`
                                                  FK, `farm_name`, address
                                                  fields, `latitude`,
                                                  `longitude`,
                                                  `total_area`,
                                                  `area_unit`, `status`,
                                                  timestamps

  `PLOTS`                 Physical plots in a     `plot_id` PK, `farm_id`
                          farm                    FK, `plot_name`,
                                                  `plot_area`, `area_unit`,
                                                  `terrain_type`,
                                                  `slope_description`,
                                                  `road_access`,
                                                  `vehicle_access_notes`,
                                                  `notes`, `status`,
                                                  timestamps

  `PLOT_RELATIONSHIPS`    Relationships between   `relationship_id` PK,
                          plots, including plots  `plot_id_1` FK,
                          with different owners   `plot_id_2` FK,
                                                  `relationship_type`,
                                                  `notes`

  `PLOT_ZONES`            Non-overlapping         `zone_id` PK, `plot_id`
                          physical portions of a  FK, `zone_name`,
                          plot                    `zone_area`, `area_unit`,
                                                  `location_description`,
                                                  `status`
  -------------------------------------------------------------------------

A default zone representing the whole plot can be created when a farmer
does not need subdivisions. Zone-area totals must be checked against
plot area after unit normalization. This is a multi-row rule and must be
enforced in a transaction/service, not by a simple row-level CHECK
constraint.

Do not store soil test history as a single static `PLOTS.soil_type`
value. Do not use a static waterlogging-risk field as a replacement for
dated field observations.

### 4.2 Crop and cultivation management

  ---------------------------------------------------------------------------------
  Table                          Purpose                 Main fields
  ------------------------------ ----------------------- --------------------------
  `CROPS`                        Crop master catalogue   `crop_id` PK, `crop_name`,
                                                         `scientific_name`,
                                                         `crop_category`,
                                                         `description`, `is_active`

  `CROP_CYCLES`                  One crop's cultivation  `crop_cycle_id` PK,
                                 lifecycle               `plot_id` FK, `crop_id`
                                                         FK, `cycle_type`,
                                                         `ratoon_parent_cycle_id`
                                                         self-FK NULL,
                                                         `ratoon_number`,
                                                         `start_date`,
                                                         `expected_harvest_date`,
                                                         `actual_end_date`,
                                                         `status`, `notes`

  `CROP_PLANTING_ARRANGEMENTS`   Planting arrangement    `arrangement_id` PK,
                                 catalogue               `arrangement_name`,
                                                         `description`

  `CULTIVATION_GROUPS`           Crops cultivated        `group_id` PK, `zone_id`
                                 together in one zone    FK, `group_type`,
                                 and period              `start_date`, `end_date`,
                                                         `notes`

  `CULTIVATION_GROUP_MEMBERS`    Crop-cycle membership   `member_id` PK, `group_id`
                                 and role in a group     FK, `crop_cycle_id` FK,
                                                         `member_role`,
                                                         `arrangement_id` FK,
                                                         `location_description`,
                                                         `notes`

  `CROP_CYCLE_SUCCESSIONS`       Crop rotation sequence  `succession_id` PK,
                                 in a zone               `zone_id` FK,
                                                         `previous_crop_cycle_id`
                                                         FK, `next_crop_cycle_id`
                                                         FK, `succession_type`

  `CROP_HARVESTS`                One or more harvests    `harvest_id` PK,
                                 from a cycle            `crop_cycle_id` FK,
                                                         `harvest_date`,
                                                         `quantity`,
                                                         `quantity_unit`,
                                                         `quality_grade`,
                                                         `selling_status`, `notes`
  ---------------------------------------------------------------------------------

#### Cultivation model rules

-   A cultivation group belongs to one `PLOT_ZONES` record.
-   A group can contain multiple crop cycles, including three or more
    crops.
-   A crop cycle can participate in multiple groups if it is planted in
    multiple zones or arrangements.
-   The physical area belongs to the zone/group context and is not
    repeated as an additive area on every crop member.
-   A member's `member_role` can describe main crop, intercrop,
    companion crop, border crop or cover crop.
-   Planting arrangement is recorded per membership, not permanently on
    the crop master.
-   Sequential crop rotation is represented by succession between crop
    cycles in a zone, not as a simultaneous mixed-cropping group.
-   Validate that all crop cycles in a group belong to the same plot as
    the group's zone.
-   Validate that succession cycles belong to the specified zone/plot
    and that dates are chronologically consistent.
-   Prevent self-succession, duplicate succession pairs and cycles that
    create invalid loops.

#### Ratoon versus rotation

Ratoon regrowth and crop rotation are separate relationships: -
`ratoon_parent_cycle_id` records sugarcane ratoon lineage. -
`CROP_CYCLE_SUCCESSIONS` records which crop cycle follows another in a
zone. - Each ratoon cycle can have multiple records in `CROP_HARVESTS`.

The exact ratoon-parent convention (always original planting versus
immediately preceding ratoon) must be chosen consistently in the service
layer. The recommended convention is to point every ratoon cycle to the
original planting cycle and retain `ratoon_number` for sequence.

### 4.3 Soil management

  -------------------------------------------------------------------------------
  Table                          Purpose                 Main fields
  ------------------------------ ----------------------- ------------------------
  `SOIL_REPORTS`                 Laboratory or manually  `soil_report_id` PK,
                                 entered reports         `plot_id` FK,
                                                         `report_date`,
                                                         `laboratory_name`,
                                                         `report_file_path`,
                                                         `source_type`,
                                                         `verification_status`,
                                                         `uploaded_by` FK,
                                                         `notes`

  `SOIL_PARAMETER_TYPES`         Parameter catalogue     `parameter_type_id` PK,
                                                         `parameter_name`,
                                                         `default_unit`,
                                                         `description`

  `SOIL_PARAMETERS`              Values reported for a   `soil_parameter_id` PK,
                                 parameter               `soil_report_id` FK,
                                                         `parameter_type_id` FK,
                                                         `parameter_value`,
                                                         `measured_unit`

  `SOIL_MOISTURE_OBSERVATIONS`   Dated moisture          `observation_id` PK,
                                 observations            `plot_id` FK,
                                                         `observed_by` FK,
                                                         `moisture_level`,
                                                         `observation_method`,
                                                         `observed_at`, `notes`
  -------------------------------------------------------------------------------

Soil moisture categories initially include `WET`, `MODERATELY_MOIST`,
`DRY` and `VERY_DRY`. They are qualitative observations, not fabricated
percentages. A soil report may omit any parameter.

### 4.4 Water, irrigation and drainage

  -----------------------------------------------------------------------------------------
  Table                               Purpose                 Main fields
  ----------------------------------- ----------------------- -----------------------------
  `WATER_SOURCES`                     Source catalogue        `water_source_id` PK,
                                                              `source_name`, `description`

  `PLOT_WATER_SOURCES`                Sources available to a  `plot_water_source_id` PK,
                                      plot                    `plot_id` FK,
                                                              `water_source_id` FK,
                                                              `availability_status`,
                                                              `availability_notes`

  `IRRIGATION_METHODS`                Application method      `method_id` PK,
                                      catalogue               `method_name`, `description`

  `PLOT_IRRIGATION_SYSTEMS`           Physical infrastructure `system_id` PK, `plot_id` FK,
                                                              `system_name`,
                                                              `infrastructure_type`,
                                                              `installation_date`,
                                                              `status`, `description`,
                                                              `notes`

  `IRRIGATION_SYSTEM_METHODS`         Methods supported by a  `system_id` FK, `method_id`
                                      system                  FK; composite PK

  `IRRIGATION_SCHEDULES`              Planned irrigation      `schedule_id` PK, `plot_id`
                                                              FK, `planned_date`,
                                                              `method_id` FK,
                                                              `water_source_id` FK,
                                                              `planned_duration_minutes`,
                                                              `status`, `created_by` FK,
                                                              `notes`

  `IRRIGATION_SCHEDULE_CROP_CYCLES`   Crop cycles covered by  `schedule_id` FK,
                                      a schedule              `crop_cycle_id` FK; composite
                                                              PK

  `IRRIGATION_LOGS`                   Actual irrigation event `irrigation_log_id` PK,
                                                              `plot_id` FK, `schedule_id`
                                                              FK NULL, `method_id` FK,
                                                              `water_source_id` FK,
                                                              `irrigation_date`,
                                                              `duration_minutes`,
                                                              `quantity`, `quantity_unit`,
                                                              `performed_by` FK, `notes`

  `IRRIGATION_LOG_CROP_CYCLES`        Crop cycles covered by  `irrigation_log_id` FK,
                                      an event                `crop_cycle_id` FK; composite
                                                              PK

  `PLOT_DRAINAGE_SYSTEMS`             Permanent/temporary     `drainage_id` PK, `plot_id`
                                      drainage infrastructure FK, `drainage_type`,
                                                              `arrangement_type`,
                                                              `location_description`,
                                                              `flow_direction`,
                                                              `installation_date`,
                                                              `status`, `notes`

  `WATER_FLOW_OBSERVATIONS`           Incoming/outgoing water `observation_id` PK,
                                      observations            `plot_id` FK, `observed_by`
                                                              FK, `observation_type`,
                                                              `water_origin`,
                                                              `flow_direction`,
                                                              `observed_at`, `severity`,
                                                              `notes`

  `PEST_OBSERVATIONS`                 Reported pest           `pest_observation_id` PK,
                                      observations            `plot_id` FK, `crop_cycle_id`
                                                              FK NULL, `pest_name`,
                                                              `observation_date`,
                                                              `severity`,
                                                              `observation_status`,
                                                              `reported_by` FK, `notes`
  -----------------------------------------------------------------------------------------

A single irrigation system may support more than one application method.
A schedule or actual irrigation event may cover multiple crop cycles in
the same plot. Validate plot consistency for every linked crop cycle.
Planned and completed irrigation records remain separate.

### 4.5 Farm activities, inventory and finance

  ---------------------------------------------------------------------------
  Table                      Purpose                 Main fields
  -------------------------- ----------------------- ------------------------
  `FARM_ACTIVITY_TYPES`      Activity catalogue      `activity_type_id` PK,
                                                     `activity_name`,
                                                     `description`

  `FARM_ACTIVITIES`          Recorded farm work      `activity_id` PK,
                                                     `plot_id` FK,
                                                     `crop_cycle_id` FK NULL,
                                                     `activity_type_id` FK,
                                                     `activity_date`,
                                                     `description`,
                                                     `labour_count`,
                                                     `labour_cost`,
                                                     `performed_by` FK,
                                                     `notes`

  `INVENTORY_ITEMS`          Farm stock items        `item_id` PK, `farm_id`
                                                     FK, `item_name`,
                                                     `item_category`, `unit`,
                                                     `minimum_stock_level`,
                                                     `is_active`

  `INVENTORY_TRANSACTIONS`   Stock movements         `transaction_id` PK,
                                                     `item_id` FK,
                                                     `transaction_type`,
                                                     `quantity`,
                                                     `transaction_date`,
                                                     `unit_price`,
                                                     `activity_id` FK NULL,
                                                     `expense_id` FK NULL,
                                                     `notes`

  `EXPENSE_CATEGORIES`       Expense catalogue       `category_id` PK,
                                                     `category_name`,
                                                     `description`

  `FARM_EXPENSES`            Expense records         `expense_id` PK,
                                                     `farm_id` FK, `plot_id`
                                                     FK NULL, `crop_cycle_id`
                                                     FK NULL, `category_id`
                                                     FK, `amount`,
                                                     `expense_date`,
                                                     `payment_method`,
                                                     `description`,
                                                     `recorded_by` FK

  `EXPENSE_ALLOCATIONS`      Distribution of shared  `allocation_id` PK,
                             expenses                `expense_id` FK,
                                                     `crop_cycle_id` FK NULL,
                                                     `plot_id` FK NULL,
                                                     `allocation_amount`

  `SALES`                    Sale header             `sale_id` PK, `farm_id`
                                                     FK, `sale_date`,
                                                     `buyer_name`,
                                                     `buyer_contact`,
                                                     `market_location`,
                                                     `notes`, `recorded_by`
                                                     FK

  `SALE_ITEMS`               Commodities in a sale   `sale_item_id` PK,
                                                     `sale_id` FK,
                                                     `crop_cycle_id` FK,
                                                     `harvest_id` FK NULL,
                                                     `quantity`, `unit`,
                                                     `price_per_unit`,
                                                     `total_amount`,
                                                     `quality_grade`

  `SALE_PAYMENTS`            Payments received for a `payment_id` PK,
                             sale                    `sale_id` FK,
                                                     `payment_date`,
                                                     `amount`,
                                                     `payment_method`,
                                                     `reference_number`,
                                                     `notes`
  ---------------------------------------------------------------------------

Rules: - Stock is calculated from inventory transactions; do not let
users independently edit a derived stock total. - Link purchase expenses
to stock movements so the same purchase is not counted twice in profit
calculations. - A sale can have multiple items and multiple payment
records. - One sale item references at most one harvest. Produce from
multiple harvests is represented by multiple sale-item rows. - Validate
that sale, crop cycle and harvest belong to the same farm/plot
context. - Shared expense allocations must not exceed the original
expense and should equal it when the expense is fully allocated. -
Crop-wise profit reports must distinguish directly attributable costs
from unallocated shared costs.

### 4.6 Weather and market intelligence

  --------------------------------------------------------------------------
  Table                      Purpose                 Main fields
  -------------------------- ----------------------- -----------------------
  `WEATHER_LOCATIONS`        Reusable                `location_id` PK,
                             coordinates/locations   `location_name`,
                                                     `latitude`, `longitude`

  `WEATHER_RECORDS`          Observations and        `weather_record_id` PK,
                             forecasts               `location_id` FK,
                                                     `record_type`,
                                                     `observation_time`,
                                                     `forecast_for`,
                                                     `temperature`,
                                                     `humidity`,
                                                     `rainfall_mm`,
                                                     `wind_speed`,
                                                     `weather_condition`,
                                                     `source_name`,
                                                     `fetched_at`

  `WEATHER_ALERTS`           Weather alerts          `alert_id` PK,
                                                     `location_id` FK,
                                                     `alert_type`,
                                                     `severity`, `title`,
                                                     `description`,
                                                     `valid_from`,
                                                     `valid_until`,
                                                     `source_name`

  `MARKET_LOCATIONS`         Market/mandi catalogue  `market_id` PK,
                                                     `market_name`, address
                                                     fields, `latitude`,
                                                     `longitude`,
                                                     `is_active`

  `MARKET_COMMODITIES`       Commodity catalogue     `commodity_id` PK,
                                                     `crop_id` FK NULL,
                                                     `commodity_name`,
                                                     `variety`, `unit`,
                                                     `is_active`

  `MARKET_PRICE_RECORDS`     Observed prices         `price_record_id` PK,
                                                     `market_id` FK,
                                                     `commodity_id` FK,
                                                     `price_date`,
                                                     `minimum_price`,
                                                     `maximum_price`,
                                                     `modal_price`,
                                                     `price_unit`,
                                                     `source_name`,
                                                     `fetched_at`

  `MARKET_PRICE_FORECASTS`   Predicted prices        `forecast_id` PK,
                                                     `market_id` FK,
                                                     `commodity_id` FK,
                                                     `forecast_date`,
                                                     `predicted_price`,
                                                     `price_unit`,
                                                     `model_id` FK NULL,
                                                     `model_version`,
                                                     `generated_at`,
                                                     `input_snapshot`
  --------------------------------------------------------------------------

Actual prices and forecasts are separate. Preserve source and retrieval
timestamps. Cache external weather and market data where appropriate.

### 4.7 ML and computer vision

  ------------------------------------------------------------------------------
  Table                         Purpose                 Main fields
  ----------------------------- ----------------------- ------------------------
  `AI_MODELS`                   Model registry          `model_id` PK,
                                                        `model_name`,
                                                        `model_type`,
                                                        `model_version`,
                                                        `framework`,
                                                        `description`,
                                                        `model_file_path`,
                                                        `status`

  `AI_PREDICTION_RUNS`          Prediction execution    `prediction_run_id` PK,
                                                        `model_id` FK,
                                                        `farmer_id` FK,
                                                        `farm_id` FK NULL,
                                                        `plot_id` FK NULL,
                                                        `crop_cycle_id` FK NULL,
                                                        `prediction_type`,
                                                        `input_snapshot`,
                                                        `execution_status`,
                                                        `generated_at`,
                                                        `execution_time_ms`

  `AI_PREDICTION_RESULTS`       One or more results per `result_id` PK,
                                run                     `prediction_run_id` FK,
                                                        `result_label`,
                                                        `predicted_value`,
                                                        `confidence_score`,
                                                        `suitability_score`,
                                                        `ranking`,
                                                        `result_details`,
                                                        `explanation`

  `CROP_IMAGES`                 Uploaded images         `image_id` PK,
                                                        `farmer_id` FK,
                                                        `plot_id` FK NULL,
                                                        `crop_cycle_id` FK NULL,
                                                        `image_path`,
                                                        `original_filename`,
                                                        `image_type`,
                                                        `uploaded_at`

  `DISEASE_DETECTIONS`          Detection execution     `detection_id` PK,
                                                        `image_id` FK,
                                                        `model_id` FK,
                                                        `detection_status`,
                                                        `overall_explanation`,
                                                        `detected_at`,
                                                        `processing_time_ms`

  `DISEASE_DETECTION_RESULTS`   Detection               `detection_result_id`
                                labels/results          PK, `detection_id` FK,
                                                        `disease_name`,
                                                        `confidence_score`,
                                                        `severity_estimate`,
                                                        `symptoms`,
                                                        `recommended_action`
  ------------------------------------------------------------------------------

Model confidence and crop suitability are different measures and must
not be presented as interchangeable. Disease identification is
preliminary and must communicate limitations.

### 4.8 RAG and assistant

  ------------------------------------------------------------------------
  Table                   Purpose                 Main fields
  ----------------------- ----------------------- ------------------------
  `KNOWLEDGE_DOCUMENTS`   Trusted document        `document_id` PK,
                          registry                `document_title`,
                                                  `document_type`,
                                                  `source_name`,
                                                  `source_url`,
                                                  `file_path`, `language`,
                                                  `publication_date`,
                                                  `checksum`, `version`,
                                                  `verification_status`,
                                                  `uploaded_by` FK

  `DOCUMENT_CHUNKS`       Extracted text chunks   `chunk_id` PK,
                                                  `document_id` FK,
                                                  `chunk_index`,
                                                  `chunk_text`,
                                                  `page_number`,
                                                  `embedding_reference`,
                                                  `embedding_model`,
                                                  `created_at`

  `AI_CONVERSATIONS`      Conversation metadata   `conversation_id` PK,
                                                  `farmer_id` FK, `title`,
                                                  `related_farm_id` FK
                                                  NULL, `related_plot_id`
                                                  FK NULL,
                                                  `conversation_status`,
                                                  `created_at`,
                                                  `updated_at`

  `AI_MESSAGES`           Conversation messages   `message_id` PK,
                                                  `conversation_id` FK,
                                                  `sender_type`,
                                                  `message_content`,
                                                  `response_status`,
                                                  `model_name`,
                                                  `tokens_used`,
                                                  `created_at`

  `MESSAGE_SOURCES`       Retrieved evidence for  `message_source_id` PK,
                          a message               `message_id` FK,
                                                  `chunk_id` FK,
                                                  `relevance_score`,
                                                  `citation_order`
  ------------------------------------------------------------------------

Vector embeddings may be stored in FAISS or Chroma; MySQL stores
document text, metadata and the vector-store reference. Keep document
version/checksum and embedding model information so reprocessing can be
tracked.

### 4.9 Agentic AI

  -------------------------------------------------------------------------
  Table                     Purpose                 Main fields
  ------------------------- ----------------------- -----------------------
  `AGENT_PLANS`             Proposed plans          `plan_id` PK,
                                                    `farmer_id` FK,
                                                    `farm_id` FK NULL,
                                                    `plot_id` FK NULL,
                                                    `conversation_id` FK
                                                    NULL, `title`,
                                                    `description`,
                                                    `plan_type`,
                                                    `plan_status`,
                                                    `generated_at`,
                                                    `expires_at`

  `AGENT_PLAN_STEPS`        Individual plan actions `step_id` PK, `plan_id`
                                                    FK, `step_number`,
                                                    `action_type`,
                                                    `description`,
                                                    `proposed_data`,
                                                    `execution_status`,
                                                    `executed_at`

  `AGENT_APPROVALS`         Plan/step decisions     `approval_id` PK,
                                                    `plan_id` FK, `step_id`
                                                    FK NULL, `approved_by`
                                                    FK, `approval_status`,
                                                    `decision_date`,
                                                    `comments`

  `AGENT_TOOL_EXECUTIONS`   Tool audit trail        `execution_id` PK,
                                                    `conversation_id` FK,
                                                    `plan_id` FK NULL,
                                                    `tool_name`,
                                                    `input_parameters`,
                                                    `execution_result`,
                                                    `execution_status`,
                                                    `started_at`,
                                                    `completed_at`,
                                                    `error_message`
  -------------------------------------------------------------------------

Backend services must verify plan status, expiry, approval scope and
step-to-plan consistency before executing a consequential action. Do not
rely on frontend button visibility as authorization.

### 4.10 Notifications and reports

  -----------------------------------------------------------------------------
  Table                        Purpose                 Main fields
  ---------------------------- ----------------------- ------------------------
  `NOTIFICATION_TYPES`         Notification catalogue  `notification_type_id`
                                                       PK, `type_name`,
                                                       `description`,
                                                       `is_active`

  `NOTIFICATIONS`              User notifications      `notification_id` PK,
                                                       `user_id` FK,
                                                       `notification_type_id`
                                                       FK, `title`, `message`,
                                                       `related_entity_type`,
                                                       `related_entity_id`,
                                                       `priority`, `is_read`,
                                                       `created_at`, `read_at`,
                                                       `expires_at`

  `NOTIFICATION_PREFERENCES`   Per-user preferences    `preference_id` PK,
                                                       `user_id` FK,
                                                       `notification_type_id`
                                                       FK, `in_app_enabled`,
                                                       `email_enabled`,
                                                       `sms_enabled`,
                                                       `updated_at`

  `REPORT_TYPES`               Report catalogue        `report_type_id` PK,
                                                       `report_name`,
                                                       `description`,
                                                       `is_active`

  `GENERATED_REPORTS`          Generated report        `report_id` PK,
                               metadata                `user_id` FK, `farm_id`
                                                       FK NULL,
                                                       `report_type_id` FK,
                                                       `title`, `format`,
                                                       `file_path`,
                                                       `filter_parameters`,
                                                       `generation_status`,
                                                       `generated_at`,
                                                       `error_message`
  -----------------------------------------------------------------------------

The notification entity pair (`related_entity_type`,
`related_entity_id`) is polymorphic and cannot have a normal foreign key
to every possible table. The service layer must validate entity
existence and user ownership. Report files are stored outside MySQL
behind authorized download routes.

## 5. Cross-table integrity rules

The following rules need service-layer validation, transactions and,
where possible, database constraints:

1.  A farmer may access only farms they own or are explicitly authorized
    to access.
2.  A plot's zones must not exceed its total area after unit conversion.
3.  All crop cycles in a cultivation group must belong to the plot
    containing that group's zone.
4.  A crop cycle's ratoon parent must be a valid cycle of the same crop
    and plot; a cycle cannot parent itself.
5.  Rotation succession must connect valid cycles in the same zone and
    preserve chronology.
6.  Irrigation schedule/event crop-cycle links must reference crop
    cycles in the same plot as the schedule/event.
7.  An expense allocation must reference a valid plot or crop cycle
    within the expense's farm, and allocation totals must not exceed the
    expense.
8.  A sale item and its harvest/crop cycle must be consistent with the
    sale's farm.
9.  Payment totals must not exceed the sale amount unless an explicit
    advance/overpayment policy is later adopted.
10. An agent step must belong to the plan named by its approval.
11. Files must be validated by size, type and ownership; never trust a
    client-supplied filesystem path.
12. Important historical records should not be cascade-deleted
    accidentally.

## 6. Indexing baseline

Create indexes for foreign keys and common filter patterns. Initial
candidates:

-   `USERS(email)` UNIQUE.
-   `FARMS(farmer_id)`.
-   `PLOTS(farm_id)`.
-   `PLOT_ZONES(plot_id)`.
-   `CROP_CYCLES(plot_id, status, start_date)`.
-   `CULTIVATION_GROUPS(zone_id, start_date)`.
-   `CULTIVATION_GROUP_MEMBERS(group_id, crop_cycle_id)` with an
    appropriate uniqueness rule.
-   `CROP_HARVESTS(crop_cycle_id, harvest_date)`.
-   `SOIL_REPORTS(plot_id, report_date)`.
-   `SOIL_MOISTURE_OBSERVATIONS(plot_id, observed_at)`.
-   `IRRIGATION_LOGS(plot_id, irrigation_date)`.
-   `FARM_EXPENSES(farm_id, expense_date)`.
-   `SALES(farm_id, sale_date)`.
-   `WEATHER_RECORDS(location_id, observation_time)`.
-   `MARKET_PRICE_RECORDS(market_id, commodity_id, price_date)`.
-   `AI_CONVERSATIONS(farmer_id, created_at)`.
-   `NOTIFICATIONS(user_id, is_read, created_at)`.

Review query plans and actual usage before adding further indexes.

## 7. Deletion policy

Use `RESTRICT` for important historical relationships unless a specific
case justifies otherwise. Use `CASCADE` only for dependent records whose
lifecycle is strictly owned by the parent and whose deletion is safe.
Use `SET NULL` only when preserving the child record without the
optional reference is meaningful.

Deactivate catalogue records that are referenced by historical data
instead of deleting them.

## 8. Implementation sequence

1.  Foundation: `USERS`, `FARMS`, `PLOTS`, `PLOT_RELATIONSHIPS`,
    `PLOT_ZONES`.
2.  Crops: crop catalogue, cycles, arrangements, cultivation
    groups/members, succession and harvests.
3.  Soil reports, parameters and moisture observations.
4.  Water sources, irrigation methods/systems/schedules/logs and
    drainage.
5.  Activities, inventory, expenses, allocations, sales, items and
    payments.
6.  Weather and market data.
7.  Model registry, prediction runs/results, images and disease
    detections.
8.  Knowledge documents, chunks, conversations, messages and sources.
9.  Agent plans, steps, approvals and tool executions.
10. Notifications, preferences, report types and generated reports.

Implement and test one group at a time. Use migrations or versioned SQL
scripts; do not repeatedly drop and recreate the database.

## 9. Required tests before declaring the database complete

-   A user can own multiple farms; farms cannot be accessed by another
    user.
-   A farm can contain multiple plots and a plot can contain multiple
    zones.
-   Zone area validation handles mixed units correctly.
-   A cultivation group supports at least four crop cycles without
    double-counting land.
-   Crop placement and group membership reject cross-plot references.
-   Multiple harvests can be recorded for one crop cycle.
-   Sugarcane ratoon lineage is distinct from crop rotation succession.
-   One irrigation schedule/event can cover multiple crop cycles in the
    same plot.
-   Soil reports can omit parameters and manual moisture observations
    work without sensors.
-   Shared expense allocation and partial sale payments calculate
    correctly.
-   Inventory purchases are not double-counted as expenses.
-   Actual market prices cannot be confused with forecasts.
-   AI results retain model/version and confidence information.
-   RAG answers can reference document chunks and page numbers.
-   An unapproved, rejected or expired agent plan cannot execute.
-   One farmer cannot retrieve another farmer's records or files.
-   Invalid foreign keys, duplicate relationships and unsafe deletes are
    rejected.

## 10. Design decisions still requiring implementation-level verification

These do not block the logical design, but must be handled consistently
during SQL and service implementation:

-   Use a canonical internal area unit (recommended: square metres) for
    comparisons; preserve the farmer's entered/display unit where
    needed.
-   Define the exact crop-cycle membership uniqueness rule if one cycle
    uses multiple arrangements inside the same group.
-   Define whether every plot must always have a default zone or whether
    zones are created only when needed. Recommended: create a default
    whole-plot zone.
-   Define ratoon parent convention consistently. Recommended: all
    ratoon cycles reference the original planting cycle.
-   Decide how to represent an irrigation event that uses multiple water
    sources or methods. The current event model supports one source and
    one method per event; split into multiple event records if necessary
    initially.
-   Add a payment status as a derived value rather than maintaining a
    manually editable status.
-   Add model-specific disease catalogues only after the selected
    dataset/model classes are known.
-   Review whether the project needs expert/farm-manager roles later.
    They are excluded from the current implementation scope.

## 11. Status

**Designed:** Logical module catalogue and principal relationships
described in this document.\
**Not yet implemented:** MySQL DDL, foreign keys, indexes, seed data and
migrations.\
**Not yet tested:** Constraint tests, ownership tests, transaction tests
and application integration.

The project status must only be changed to implemented/tested after the
corresponding work is performed and verified.
