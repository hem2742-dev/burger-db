-- ============================================================
--  🍔 Burger Ordering System — T-SQL (SQL Server / SSMS)
-- ============================================================

USE master;
GO

-- إنشاء قاعدة البيانات لو مش موجودة
IF NOT EXISTS (SELECT name FROM sys.databases WHERE name = N'BurgerDB')
BEGIN
    CREATE DATABASE BurgerDB;
END
GO

USE BurgerDB;
GO

-- ============================================================
-- حذف الجداول لو موجودة (بالترتيب الصح)
-- ============================================================
IF OBJECT_ID('dbo.Order_Item_Extras', 'U') IS NOT NULL DROP TABLE dbo.Order_Item_Extras;
IF OBJECT_ID('dbo.Order_Items',       'U') IS NOT NULL DROP TABLE dbo.Order_Items;
IF OBJECT_ID('dbo.Orders',            'U') IS NOT NULL DROP TABLE dbo.Orders;
IF OBJECT_ID('dbo.Menu_Items',        'U') IS NOT NULL DROP TABLE dbo.Menu_Items;
IF OBJECT_ID('dbo.Extras',            'U') IS NOT NULL DROP TABLE dbo.Extras;
IF OBJECT_ID('dbo.Categories',        'U') IS NOT NULL DROP TABLE dbo.Categories;
IF OBJECT_ID('dbo.Users',             'U') IS NOT NULL DROP TABLE dbo.Users;
GO

-- ============================================================
-- 1. USERS
-- ============================================================
CREATE TABLE dbo.Users (
    user_id       INT            IDENTITY(1,1) PRIMARY KEY,
    full_name     NVARCHAR(100)  NOT NULL,
    email         NVARCHAR(150)  NOT NULL UNIQUE,
    phone         NVARCHAR(20)   NOT NULL,
    address       NVARCHAR(MAX),
    password_hash NVARCHAR(255)  NOT NULL,
    created_at    DATETIME2      NOT NULL DEFAULT SYSDATETIME(),
    updated_at    DATETIME2      NOT NULL DEFAULT SYSDATETIME()
);
GO

-- ============================================================
-- 2. CATEGORIES
-- ============================================================
CREATE TABLE dbo.Categories (
    category_id  INT           IDENTITY(1,1) PRIMARY KEY,
    name         NVARCHAR(80)  NOT NULL,
    description  NVARCHAR(MAX),
    sort_order   INT           NOT NULL DEFAULT 0,
    is_active    BIT           NOT NULL DEFAULT 1,
    created_at   DATETIME2     NOT NULL DEFAULT SYSDATETIME()
);
GO

-- ============================================================
-- 3. MENU_ITEMS
-- ============================================================
CREATE TABLE dbo.Menu_Items (
    item_id      INT             IDENTITY(1,1) PRIMARY KEY,
    category_id  INT             NOT NULL,
    name         NVARCHAR(150)   NOT NULL,
    description  NVARCHAR(MAX),
    base_price   DECIMAL(10,2)   NOT NULL CHECK (base_price >= 0),
    image_url    NVARCHAR(500),
    is_available BIT             NOT NULL DEFAULT 1,
    created_at   DATETIME2       NOT NULL DEFAULT SYSDATETIME(),
    updated_at   DATETIME2       NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT FK_MenuItem_Category
        FOREIGN KEY (category_id) REFERENCES dbo.Categories(category_id)
        ON DELETE NO ACTION ON UPDATE CASCADE
);
GO

-- ============================================================
-- 4. EXTRAS
-- ============================================================
CREATE TABLE dbo.Extras (
    extra_id     INT            IDENTITY(1,1) PRIMARY KEY,
    name         NVARCHAR(100)  NOT NULL,
    extra_price  DECIMAL(10,2)  NOT NULL DEFAULT 0.00 CHECK (extra_price >= 0),
    is_available BIT            NOT NULL DEFAULT 1,
    created_at   DATETIME2      NOT NULL DEFAULT SYSDATETIME()
);
GO

-- ============================================================
-- 5. ORDERS
-- ============================================================
CREATE TABLE dbo.Orders (
    order_id          INT            IDENTITY(1,1) PRIMARY KEY,
    user_id           INT            NOT NULL,
    order_date        DATETIME2      NOT NULL DEFAULT SYSDATETIME(),
    total_amount      DECIMAL(10,2)  NOT NULL DEFAULT 0.00 CHECK (total_amount >= 0),
    status            NVARCHAR(20)   NOT NULL DEFAULT 'pending'
                          CONSTRAINT CHK_Order_Status CHECK (
                              status IN (
                                  'pending',
                                  'confirmed',
                                  'preparing',
                                  'out_for_delivery',
                                  'delivered',
                                  'cancelled'
                              )
                          ),
    delivery_address  NVARCHAR(MAX)  NOT NULL,
    notes             NVARCHAR(MAX),
    updated_at        DATETIME2      NOT NULL DEFAULT SYSDATETIME(),

    CONSTRAINT FK_Order_User
        FOREIGN KEY (user_id) REFERENCES dbo.Users(user_id)
        ON DELETE NO ACTION ON UPDATE CASCADE
);
GO

-- ============================================================
-- 6. ORDER_ITEMS
-- ============================================================
CREATE TABLE dbo.Order_Items (
    order_item_id  INT            IDENTITY(1,1) PRIMARY KEY,
    order_id       INT            NOT NULL,
    item_id        INT            NOT NULL,
    quantity       INT            NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price     DECIMAL(10,2)  NOT NULL CHECK (unit_price >= 0),

    CONSTRAINT FK_OrderItem_Order
        FOREIGN KEY (order_id) REFERENCES dbo.Orders(order_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT FK_OrderItem_MenuItem
        FOREIGN KEY (item_id) REFERENCES dbo.Menu_Items(item_id)
        ON DELETE NO ACTION ON UPDATE CASCADE
);
GO

-- ============================================================
-- 7. ORDER_ITEM_EXTRAS  (Junction Table — M:N)
-- ============================================================
CREATE TABLE dbo.Order_Item_Extras (
    order_item_id  INT  NOT NULL,
    extra_id       INT  NOT NULL,
    quantity       INT  NOT NULL DEFAULT 1 CHECK (quantity > 0),

    CONSTRAINT PK_OrderItemExtras
        PRIMARY KEY (order_item_id, extra_id),

    CONSTRAINT FK_OIE_OrderItem
        FOREIGN KEY (order_item_id) REFERENCES dbo.Order_Items(order_item_id)
        ON DELETE CASCADE ON UPDATE CASCADE,

    CONSTRAINT FK_OIE_Extra
        FOREIGN KEY (extra_id) REFERENCES dbo.Extras(extra_id)
        ON DELETE NO ACTION ON UPDATE CASCADE
);
GO

-- ============================================================
-- INDEXES
-- ============================================================
CREATE INDEX IX_MenuItems_Category  ON dbo.Menu_Items  (category_id);
CREATE INDEX IX_Orders_User         ON dbo.Orders      (user_id);
CREATE INDEX IX_Orders_Status       ON dbo.Orders      (status);
CREATE INDEX IX_Orders_Date         ON dbo.Orders      (order_date);
CREATE INDEX IX_OrderItems_Order    ON dbo.Order_Items (order_id);
CREATE INDEX IX_OrderItems_Item     ON dbo.Order_Items (item_id);
GO

-- ============================================================
-- SEED DATA — بيانات تجريبية
-- ============================================================

-- Categories
INSERT INTO dbo.Categories (name, description, sort_order) VALUES
(N'Burgers',   N'برجر طازج مع خبز مشوي',               1),
(N'Sides',     N'جانبيات — بطاطس، حلقات بصل، كول سلو', 2),
(N'Drinks',    N'مشروبات ساخنة وباردة',                3),
(N'Desserts',  N'حلويات وآيس كريم',                    4);
GO

-- Menu Items
INSERT INTO dbo.Menu_Items (category_id, name, description, base_price) VALUES
(1, N'Classic Burger',  N'برجر لحم بقري كلاسيك مع خس وطماطم',  45.00),
(1, N'Smash Burger',    N'برجر مدمج مع جبن أمريكي',             55.00),
(1, N'Crispy Chicken',  N'برجر فراخ مقرمش بصوص خاص',           50.00),
(2, N'French Fries',    N'بطاطس مقلية مقرمشة',                  20.00),
(2, N'Onion Rings',     N'حلقات بصل مقلية بعجينة خفيفة',        25.00),
(3, N'Soft Drink',      N'مشروب غازي — كولا أو بيبسي أو 7UP',   15.00),
(3, N'Fresh Juice',     N'عصير طازج',                           20.00);
GO

-- Extras
INSERT INTO dbo.Extras (name, extra_price) VALUES
(N'Cheddar Cheese',  5.00),
(N'Mozzarella',      5.00),
(N'Jalapeno',        3.00),
(N'Extra Sauce',     3.00),
(N'Grilled Onions',  4.00),
(N'Pickles',         2.00),
(N'Crispy Bacon',   10.00);
GO

-- Users
INSERT INTO dbo.Users (full_name, email, phone, address, password_hash) VALUES
(N'Ahmed Mohamed', N'ahmed@example.com', N'01001234567', N'15 شارع النصر، المعادي، القاهرة',     N'$2b$12$hash1'),
(N'Sara Hassan',   N'sara@example.com',  N'01112345678', N'7 شارع التحرير، الدقي، الجيزة',       N'$2b$12$hash2'),
(N'Mohamed Ali',   N'moh@example.com',   N'01223456789', N'22 شارع الأزهر، مصر الجديدة، القاهرة',N'$2b$12$hash3');
GO

-- Order تجريبي
INSERT INTO dbo.Orders (user_id, total_amount, status, delivery_address, notes)
VALUES (1, 113.00, N'confirmed', N'15 شارع النصر، المعادي، القاهرة', N'بدون بصل من فضلك');
GO

-- Order Items
INSERT INTO dbo.Order_Items (order_id, item_id, quantity, unit_price) VALUES
(1, 1, 2, 45.00),
(1, 4, 1, 20.00),
(1, 6, 1, 15.00);
GO

-- Order Item Extras
INSERT INTO dbo.Order_Item_Extras (order_item_id, extra_id, quantity) VALUES
(1, 1, 1),
(1, 3, 1),
(1, 4, 2);
GO

-- ============================================================
-- VIEWS
-- ============================================================

-- ملخص الطلبات
CREATE OR ALTER VIEW dbo.vw_Order_Summary AS
SELECT
    o.order_id,
    u.full_name        AS customer_name,
    u.phone,
    u.email,
    o.order_date,
    o.status,
    o.total_amount,
    o.delivery_address,
    o.notes
FROM dbo.Orders o
JOIN dbo.Users u ON u.user_id = o.user_id;
GO

-- تفاصيل الأصناف والإضافات
CREATE OR ALTER VIEW dbo.vw_Order_Items_Detail AS
SELECT
    oi.order_item_id,
    oi.order_id,
    mi.name                           AS item_name,
    oi.quantity,
    oi.unit_price,
    (oi.quantity * oi.unit_price)     AS item_subtotal,
    e.name                            AS extra_name,
    e.extra_price,
    oie.quantity                      AS extra_qty
FROM dbo.Order_Items oi
JOIN  dbo.Menu_Items        mi  ON mi.item_id       = oi.item_id
LEFT JOIN dbo.Order_Item_Extras oie ON oie.order_item_id = oi.order_item_id
LEFT JOIN dbo.Extras        e   ON e.extra_id       = oie.extra_id;
GO

-- ============================================================
-- TEST QUERIES
-- ============================================================
SELECT * FROM dbo.vw_Order_Summary;
SELECT * FROM dbo.vw_Order_Items_Detail;
GO

PRINT N'✅ BurgerDB created successfully!';
GO
