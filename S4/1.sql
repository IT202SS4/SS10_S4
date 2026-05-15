CREATE DATABASE IF NOT EXISTS rikkei_clinic_db;
USE rikkei_clinic_db;

-- =========================================
-- 1. TẠO CẤU TRÚC DỮ LIỆU
-- =========================================

CREATE TABLE departments (
    department_id INT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL
);

CREATE TABLE patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    age INT NOT NULL,
    phone VARCHAR(15) NOT NULL,
    room_number VARCHAR(10),
    hiv_status VARCHAR(20),
    mental_health_history TEXT,
    department_id INT,
    FOREIGN KEY (department_id) REFERENCES departments(department_id)
);

CREATE TABLE invoices (
    invoice_id INT PRIMARY KEY,
    patient_id INT,
    amount DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

CREATE TABLE pharmacy_inventory (
    inventory_id INT PRIMARY KEY AUTO_INCREMENT,
    drug_name VARCHAR(255) NOT NULL,
    batch_number VARCHAR(50) NOT NULL,
    expiry_date DATE NOT NULL,
    quantity INT NOT NULL
);

CREATE TABLE medical_records (
    record_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_name VARCHAR(100) NOT NULL,
    diagnosis TEXT NOT NULL,
    total_cost DECIMAL(10,2) NOT NULL,
    paid_amount DECIMAL(10,2) DEFAULT 0
);

CREATE TABLE vitals_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    patient_id INT,
    heart_rate INT CHECK (heart_rate > 0),
    record_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id)
);

-- =========================================
-- 2. CHÈN DỮ LIỆU MẪU
-- =========================================

INSERT INTO departments (department_id, department_name) VALUES
(1, 'Khoa Noi'),
(2, 'Khoa Ngoai');

INSERT INTO patients (patient_id, full_name, age, phone, room_number, hiv_status, mental_health_history, department_id) VALUES
(1, 'Nguyen Van A', 45, '0901234567', '101A', 'Negative', 'None', 1),
(2, 'Tran Thi B', 30, '0912345678', '102B', 'Positive', 'Depression 2020', 1),
(3, 'Le Hoang C', 50, '0923456789', '103A', 'Negative', 'Anxiety', 2);

INSERT INTO invoices (invoice_id, patient_id, amount) VALUES
(101, 1, 500000),
(102, 2, 300000),
(103, 3, 1000000);

INSERT INTO pharmacy_inventory (drug_name, batch_number, expiry_date, quantity) VALUES
('Paracetamol', 'B001', '2026-12-31', 500),
('Amoxicillin', 'B002', '2025-10-15', 300),
('Ibuprofen', 'B003', '2027-01-20', 1000),
('Paracetamol', 'B004', '2025-08-01', 200);

INSERT INTO medical_records (patient_name, diagnosis, total_cost, paid_amount) VALUES
('Nguyen Van A', 'Nhiem trung duong ruot', 1500000, 500000),
('Tran Thi B', 'Giai phau tham my', 50000000, 50000000),
('Le Hoang C', 'Viem da co dia', 2000000, 0);

INSERT INTO vitals_logs (patient_id, heart_rate, record_time) VALUES
(1, 80, '2026-05-14 08:00:00'),
(1, 130, '2026-05-14 08:15:00'),
(2, 75, '2026-05-14 08:10:00');

-- =========================================
-- PHẦN A - PHÂN TÍCH VÀ ĐỀ XUẤT GIẢI PHÁP
-- =========================================

-- =========================================
-- GIẢI PHÁP 1: SỬ DỤNG 2 SINGLE INDEX
-- =========================================

CREATE INDEX idx_drug_name
ON pharmacy_inventory(drug_name);

CREATE INDEX idx_expiry_date
ON pharmacy_inventory(expiry_date);

-- Phân tích:
-- Hệ thống có thể dùng Index Merge
-- Nhưng vẫn phải kết hợp 2 Index riêng biệt
-- Hiệu năng tốt hơn Full Table Scan
-- Tuy nhiên chưa tối ưu nhất cho truy vấn nhiều điều kiện

-- =========================================
-- GIẢI PHÁP 2: SỬ DỤNG COMPOSITE INDEX
-- =========================================

CREATE INDEX idx_drug_expiry
ON pharmacy_inventory(drug_name, expiry_date);

-- Phân tích:
-- Composite Index tối ưu cho:
-- WHERE drug_name = ...
-- AND expiry_date <= ...
-- Database chỉ cần quét đúng vùng dữ liệu liên quan
-- Giảm đáng kể số lượng row phải đọc

-- =========================================
-- SO SÁNH 2 GIẢI PHÁP
-- =========================================

/*
+----------------------+----------------------+----------------------+
| Tiêu chí             | 2 Single Index      | Composite Index      |
+----------------------+----------------------+----------------------+
| Tốc độ SELECT        | Khá tốt             | Tốt nhất             |
| Tốc độ INSERT        | Chậm hơn            | Tốt hơn              |
| Tốc độ UPDATE        | Chậm hơn            | Tốt hơn              |
| Tối ưu WHERE nhiều   | Chưa tối ưu hoàn toàn| Tối ưu nhất         |
| Full Table Scan      | Có thể vẫn xảy ra   | Hạn chế tối đa       |
| Execution Plan       | Index Merge         | Direct Index Scan    |
+----------------------+----------------------+----------------------+
*/

-- Kết luận:
-- Composite Index là giải pháp tối ưu nhất
-- vì truy vấn luôn lọc theo:
-- drug_name + expiry_date

-- =========================================
-- PHẦN B - TRIỂN KHAI VÀ NGHIỆM THU
-- =========================================

-- =========================================
-- KỊCH BẢN 1
-- TÌM KIẾM CHÍNH XÁC
-- =========================================

EXPLAIN
SELECT *
FROM pharmacy_inventory
WHERE drug_name = 'Paracetamol'
AND expiry_date <= '2026-12-31';

-- Kỳ vọng:
-- type != ALL
-- key = idx_drug_expiry
-- Database sử dụng Composite Index
-- Không còn Full Table Scan

SELECT *
FROM pharmacy_inventory
WHERE drug_name = 'Paracetamol'
AND expiry_date <= '2026-12-31';

-- =========================================
-- KỊCH BẢN 2
-- TÌM KIẾM LIKE TẬN DỤNG INDEX
-- =========================================

EXPLAIN
SELECT *
FROM pharmacy_inventory
WHERE drug_name LIKE 'Paracetamol%';

-- Phân tích:
-- LIKE 'Paracetamol%'
-- vẫn sử dụng được Index
-- vì chuỗi bắt đầu cố định

SELECT *
FROM pharmacy_inventory
WHERE drug_name LIKE 'Paracetamol%';

-- =========================================
-- TRƯỜNG HỢP GÂY FULL TABLE SCAN
-- =========================================

EXPLAIN
SELECT *
FROM pharmacy_inventory
WHERE drug_name LIKE '%Paracetamol%';

-- Phân tích:
-- '%Paracetamol%'
-- bắt đầu bằng ký tự %
-- MySQL không xác định được điểm bắt đầu tìm kiếm
-- nên không thể sử dụng Index
-- Database buộc phải quét toàn bộ bảng
-- type = ALL