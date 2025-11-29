create database InventoryManagement;
use InventoryManagement;
create table products (
productID int primary key auto_increment,
productName varchar(100),
quantity int
);
create table inventoryChanges (
changeID int primary key auto_increment,
productID int not null,
oldQuantity int,
newQuantity int,
changeDate datetime,
foreign key (productID) references products(productID)
);

-- 1. Tạo Trigger AfterProductUpdate để ghi lại các thay đổi số lượng hàng:
DELIMITER $$
CREATE TRIGGER AfterProductUpdate
AFTER UPDATE ON products
FOR EACH ROW
BEGIN
    IF OLD.quantity <> NEW.quantity THEN
        INSERT INTO InventoryChanges (oldQuantity, newQuantity, changeDate)
        VALUES (OLD.quantity, NEW.quantity, NOW());
    END IF;
END$$
DELIMITER ;

-- 2. Tạo Trigger BeforeProductDelete để kiểm tra số lượng sản phẩm trước khi xóa:
DELIMITER $$
CREATE TRIGGER BeforeProductDelete
BEFORE DELETE ON Products
FOR EACH ROW
BEGIN
    IF OLD.quantity > 10 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Khong the xoa san pham co so luong lon hon 10!';
    END IF;
END$$
DELIMITER ;

-- 3. Tạo Trigger AfterProductUpdateSetDate để cập nhật trường LastUpdated khi có thay đổi
ALTER TABLE Products
ADD COLUMN LastUpdated DATETIME;
DELIMITER $$
CREATE TRIGGER AfterProductUpdateSetDate
AFTER UPDATE ON Products
FOR EACH ROW
BEGIN
    UPDATE Products
    SET LastUpdated = NOW()
    WHERE productID = NEW.productID;
END$$
DELIMITER ;

-- 4. Tạo Trigger AfterProductUpdateSummary để cập nhật tổng số lượng hàng trong ProductSummary 
-- mỗi khi có thay đổi số lượng hàng trong Products:
-- Tạo bảng ProductSummary:
create table ProductSummary (
SummaryID int primary key,
TotalQuantity int
);
-- Thêm một bản ghi khởi tạo vào bảng ProductSummary
INSERT INTO ProductSummary (SummaryID, TotalQuantity)
VALUES (1, 0);
-- Tạo Trigger AfterProductUpdateSummary
DELIMITER $$
CREATE TRIGGER AfterProductUpdateSummary
AFTER UPDATE ON Products
FOR EACH ROW
BEGIN
    UPDATE ProductSummary
    SET TotalQuantity = (SELECT SUM(quantity) FROM Products)
    WHERE SummaryID = 1;
END$$
DELIMITER ;

-- 5. Ghi Lịch Sử Thay Đổi Số Lượng Với Phân Loại
-- Tạo  bảng  InventoryChangeHistory: 
create table InventoryChangeHistory (
historyID int primary key auto_increment,
productID int not null,
oldQuantity int,
newQuantity int,
changeType enum('increase', 'Decrease'),
changeDate datetime,
foreign key (productID) references Products(productID)
);
-- Tạo Trigger AfterProductUpdateHistory để ghi lại lịch sử thay đổi số lượng và phân loại thay đổi
DELIMITER $$
CREATE TRIGGER AfterProductUpdateHistory
AFTER UPDATE ON Products
FOR EACH ROW
BEGIN
    IF OLD.quantity <> NEW.quantity THEN
        INSERT INTO InventoryChangeHistory
        (productID, oldQuantity, newQuantity, changeType, changeDate)
        VALUES (
            NEW.productID,
            OLD.quantity,
            NEW.quantity,
            CASE WHEN NEW.quantity > OLD.quantity THEN 'Increase' ELSE 'Decrease' END,
            NOW()
        );
    END IF;
END$$
DELIMITER ;

-- 6. Đồng Bộ Dữ Liệu Giữa Các Bảng