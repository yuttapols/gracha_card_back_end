-- ============================================================
-- gacha_card_db
-- Modules: Users, Card (Master), Gacha, Inventory, Currency, History
-- Types: ใช้ BIGINT/INT/DECIMAL ทั้งหมด (Spring Boot JPA friendly)
--   BIGINT  → Long
--   INT     → Integer
--   BOOLEAN → Boolean
--   DECIMAL → BigDecimal
--   ENUM    → Java enum + @Enumerated(EnumType.STRING)
-- ============================================================

CREATE DATABASE IF NOT EXISTS gacha_card_db
    DEFAULT CHARACTER SET = 'utf8mb4'
    DEFAULT COLLATE = 'utf8mb4_unicode_ci';

USE gacha_card_db;

-- ============================================================
-- MODULE: Users (Register / Login)
-- ============================================================

CREATE TABLE users (
    user_id       BIGINT       AUTO_INCREMENT PRIMARY KEY,   -- Long
    username      VARCHAR(50)  NOT NULL UNIQUE,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,                      -- BCrypt hash
    display_name  VARCHAR(100),
    avatar_url    VARCHAR(500),
    role          ENUM('player','admin') NOT NULL DEFAULT 'player',
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,         -- Boolean
    last_login_at DATETIME,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    INDEX idx_users_role       (role),
    INDEX idx_users_is_active  (is_active),
    INDEX idx_users_created_at (created_at)
);

-- ============================================================
-- MODULE: Card System (Master Data)
-- ============================================================

CREATE TABLE card_rarities (
    rarity_id    INT          AUTO_INCREMENT PRIMARY KEY,    -- Integer
    rarity_name  VARCHAR(50)  NOT NULL UNIQUE,
    rarity_color VARCHAR(10)  NOT NULL DEFAULT '#FFFFFF',
    sort_order   INT          NOT NULL DEFAULT 0,            -- Integer

    INDEX idx_rarities_sort (sort_order)
);

CREATE TABLE card_types (
    type_id     INT          AUTO_INCREMENT PRIMARY KEY,     -- Integer
    type_name   VARCHAR(50)  NOT NULL UNIQUE,
    description VARCHAR(255)
);

CREATE TABLE cards (
    card_id     BIGINT       AUTO_INCREMENT PRIMARY KEY,     -- Long
    card_name   VARCHAR(100) NOT NULL,
    description TEXT,
    rarity_id   INT          NOT NULL,                       -- Integer (FK → card_rarities)
    type_id     INT,                                         -- Integer (FK → card_types)
    image_url   VARCHAR(500),
    atk         INT          NOT NULL DEFAULT 0,             -- Integer
    def         INT          NOT NULL DEFAULT 0,             -- Integer
    hp          INT          NOT NULL DEFAULT 0,             -- Integer
    is_active   BOOLEAN      NOT NULL DEFAULT TRUE,
    created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_card_rarity FOREIGN KEY (rarity_id) REFERENCES card_rarities(rarity_id),
    CONSTRAINT fk_card_type   FOREIGN KEY (type_id)   REFERENCES card_types(type_id),

    INDEX idx_cards_rarity      (rarity_id),
    INDEX idx_cards_type        (type_id),
    INDEX idx_cards_is_active   (is_active),
    INDEX idx_cards_rarity_type (rarity_id, type_id)
);

-- ============================================================
-- MODULE: Currency System
-- ============================================================

CREATE TABLE currencies (
    currency_id   INT          AUTO_INCREMENT PRIMARY KEY,   -- Integer
    currency_name VARCHAR(50)  NOT NULL UNIQUE,
    currency_code VARCHAR(10)  NOT NULL UNIQUE,
    icon_url      VARCHAR(500),
    description   VARCHAR(255),
    is_premium    BOOLEAN      NOT NULL DEFAULT FALSE,
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,

    INDEX idx_currencies_is_premium (is_premium),
    INDEX idx_currencies_is_active  (is_active)
);

CREATE TABLE user_wallets (
    wallet_id   BIGINT   AUTO_INCREMENT PRIMARY KEY,         -- Long
    user_id     BIGINT   NOT NULL,                           -- Long (FK → users)
    currency_id INT      NOT NULL,                           -- Integer (FK → currencies)
    balance     BIGINT   NOT NULL DEFAULT 0,                 -- Long
    updated_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uq_user_currency (user_id, currency_id),
    CONSTRAINT fk_wallet_user     FOREIGN KEY (user_id)     REFERENCES users(user_id)      ON DELETE CASCADE,
    CONSTRAINT fk_wallet_currency FOREIGN KEY (currency_id) REFERENCES currencies(currency_id)
);

-- ============================================================
-- MODULE: Gacha System
-- ============================================================

CREATE TABLE gacha_banners (
    banner_id     BIGINT       AUTO_INCREMENT PRIMARY KEY,   -- Long
    banner_name   VARCHAR(100) NOT NULL,
    description   TEXT,
    image_url     VARCHAR(500),
    cost_per_pull INT          NOT NULL DEFAULT 0,           -- Integer
    currency_id   INT          NOT NULL,                     -- Integer (FK → currencies)
    pity_limit    INT          NOT NULL DEFAULT 90,          -- Integer
    is_active     BOOLEAN      NOT NULL DEFAULT TRUE,
    start_date    DATETIME,
    end_date      DATETIME,
    created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_banner_currency FOREIGN KEY (currency_id) REFERENCES currencies(currency_id),

    INDEX idx_banners_is_active (is_active),
    INDEX idx_banners_dates     (start_date, end_date),
    INDEX idx_banners_currency  (currency_id)
);

CREATE TABLE gacha_banner_cards (
    id          BIGINT       AUTO_INCREMENT PRIMARY KEY,     -- Long
    banner_id   BIGINT       NOT NULL,                       -- Long (FK → gacha_banners)
    card_id     BIGINT       NOT NULL,                       -- Long (FK → cards)
    drop_rate   DECIMAL(8,6) NOT NULL,                       -- BigDecimal (0.006000 = 0.6%)
    is_featured BOOLEAN      NOT NULL DEFAULT FALSE,
    is_pity     BOOLEAN      NOT NULL DEFAULT FALSE,

    UNIQUE KEY uq_banner_card (banner_id, card_id),
    CONSTRAINT fk_bc_banner FOREIGN KEY (banner_id) REFERENCES gacha_banners(banner_id) ON DELETE CASCADE,
    CONSTRAINT fk_bc_card   FOREIGN KEY (card_id)   REFERENCES cards(card_id),

    INDEX idx_bc_card_id  (card_id),
    INDEX idx_bc_featured (banner_id, is_featured),
    INDEX idx_bc_pity     (banner_id, is_pity)
);

CREATE TABLE user_pity (
    pity_id    BIGINT   AUTO_INCREMENT PRIMARY KEY,          -- Long
    user_id    BIGINT   NOT NULL,                            -- Long (FK → users)
    banner_id  BIGINT   NOT NULL,                            -- Long (FK → gacha_banners)
    pull_count INT      NOT NULL DEFAULT 0,                  -- Integer
    updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uq_user_banner_pity (user_id, banner_id),
    CONSTRAINT fk_pity_user   FOREIGN KEY (user_id)   REFERENCES users(user_id)           ON DELETE CASCADE,
    CONSTRAINT fk_pity_banner FOREIGN KEY (banner_id) REFERENCES gacha_banners(banner_id) ON DELETE CASCADE
);

-- ============================================================
-- MODULE: Inventory System
-- ============================================================

CREATE TABLE user_inventory (
    inventory_id BIGINT   AUTO_INCREMENT PRIMARY KEY,        -- Long
    user_id      BIGINT   NOT NULL,                          -- Long (FK → users)
    card_id      BIGINT   NOT NULL,                          -- Long (FK → cards)
    quantity     INT      NOT NULL DEFAULT 1,                -- Integer
    is_favorite  BOOLEAN  NOT NULL DEFAULT FALSE,
    obtained_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    UNIQUE KEY uq_inventory_user_card (user_id, card_id),
    CONSTRAINT fk_inv_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    CONSTRAINT fk_inv_card FOREIGN KEY (card_id) REFERENCES cards(card_id),

    INDEX idx_inv_card_id     (card_id),
    INDEX idx_inv_is_favorite (user_id, is_favorite),
    INDEX idx_inv_obtained_at (user_id, obtained_at)
);

-- ============================================================
-- MODULE: History System
-- ============================================================

CREATE TABLE gacha_pull_history (
    history_id  BIGINT   AUTO_INCREMENT PRIMARY KEY,         -- Long
    user_id     BIGINT   NOT NULL,                           -- Long (FK → users)
    banner_id   BIGINT   NOT NULL,                           -- Long (FK → gacha_banners)
    card_id     BIGINT   NOT NULL,                           -- Long (FK → cards)
    pull_cost   INT      NOT NULL,                           -- Integer
    currency_id INT      NOT NULL,                           -- Integer (FK → currencies)
    pity_count  INT      NOT NULL DEFAULT 0,                 -- Integer
    is_pity     BOOLEAN  NOT NULL DEFAULT FALSE,
    created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_pull_user     FOREIGN KEY (user_id)     REFERENCES users(user_id)           ON DELETE CASCADE,
    CONSTRAINT fk_pull_banner   FOREIGN KEY (banner_id)   REFERENCES gacha_banners(banner_id),
    CONSTRAINT fk_pull_card     FOREIGN KEY (card_id)     REFERENCES cards(card_id),
    CONSTRAINT fk_pull_currency FOREIGN KEY (currency_id) REFERENCES currencies(currency_id),

    INDEX idx_pull_user        (user_id),
    INDEX idx_pull_banner      (banner_id),
    INDEX idx_pull_date        (created_at),
    INDEX idx_pull_user_banner (user_id, banner_id),
    INDEX idx_pull_card        (card_id),
    INDEX idx_pull_user_date   (user_id, created_at)
);

CREATE TABLE currency_transactions (
    transaction_id   BIGINT       AUTO_INCREMENT PRIMARY KEY, -- Long
    user_id          BIGINT       NOT NULL,                   -- Long (FK → users)
    currency_id      INT          NOT NULL,                   -- Integer (FK → currencies)
    amount           BIGINT       NOT NULL,                   -- Long (บวก = รับ, ลบ = จ่าย)
    balance_after    BIGINT       NOT NULL,                   -- Long (audit trail)
    transaction_type ENUM(
        'TOP_UP',
        'DAILY_REWARD',
        'QUEST_REWARD',
        'GACHA_SPEND',
        'ADMIN_ADJUST'
    ) NOT NULL,                                               -- Java enum + @Enumerated(STRING)
    reference_id     BIGINT,                                  -- Long (nullable FK to pull_history)
    note             VARCHAR(255),
    created_at       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_tx_user     FOREIGN KEY (user_id)     REFERENCES users(user_id)       ON DELETE CASCADE,
    CONSTRAINT fk_tx_currency FOREIGN KEY (currency_id) REFERENCES currencies(currency_id),

    INDEX idx_tx_user          (user_id),
    INDEX idx_tx_date          (created_at),
    INDEX idx_tx_type          (transaction_type),
    INDEX idx_tx_user_currency (user_id, currency_id),
    INDEX idx_tx_user_date     (user_id, created_at)
);

-- ============================================================
-- Seed: Rarities
-- ============================================================

INSERT INTO card_rarities (rarity_name, rarity_color, sort_order) VALUES
    ('COMMON',    '#9E9E9E', 1),
    ('UNCOMMON',  '#4CAF50', 2),
    ('RARE',      '#2196F3', 3),
    ('EPIC',      '#9C27B0', 4),
    ('LEGENDARY', '#FF9800', 5);

-- ============================================================
-- Seed: Card Types
-- ============================================================

INSERT INTO card_types (type_name, description) VALUES
    ('ATTACK',  'High offensive power'),
    ('DEFENSE', 'High defensive stats'),
    ('SUPPORT', 'Buff / heal allies'),
    ('MAGIC',   'Magic / special ability');

-- ============================================================
-- Seed: Currencies
-- ============================================================

INSERT INTO currencies (currency_name, currency_code, description, is_premium) VALUES
    ('Gems',  'GEM',  'Premium currency (paid)',  TRUE),
    ('Coins', 'COIN', 'Free in-game currency',    FALSE);
