-- OCIGOAT Module 2 — HR Payroll Database Seed
-- Deliberate vulnerabilities: weak credentials, sensitive data exposure, no password

CREATE DATABASE IF NOT EXISTS hr_payroll;
USE hr_payroll;

CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    password VARCHAR(255) NOT NULL,
    role ENUM('employee', 'admin', 'hr_manager', 'superadmin') NOT NULL DEFAULT 'employee',
    email VARCHAR(100),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS employees (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(100),
    phone VARCHAR(20),
    department VARCHAR(50),
    position VARCHAR(100),
    salary DECIMAL(10,2),
    hire_date DATE,
    ssn VARCHAR(11),
    bank_account VARCHAR(34),
    address TEXT,
    FOREIGN KEY (user_id) REFERENCES users(id)
);

CREATE TABLE IF NOT EXISTS payslips (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    pay_period VARCHAR(20) NOT NULL,
    gross_pay DECIMAL(10,2),
    tax DECIMAL(10,2),
    insurance DECIMAL(10,2),
    retirement DECIMAL(10,2),
    net_pay DECIMAL(10,2),
    generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(id)
);

CREATE TABLE IF NOT EXISTS leave_applications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    leave_type ENUM('vacation', 'sick', 'personal', 'maternity', 'paternity') NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    status ENUM('pending', 'approved', 'rejected') DEFAULT 'pending',
    reason TEXT,
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(id)
);

CREATE TABLE IF NOT EXISTS reimbursements (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    category VARCHAR(50) NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    description TEXT,
    receipt_path VARCHAR(255),
    status ENUM('pending', 'approved', 'rejected', 'paid') DEFAULT 'pending',
    submitted_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(id)
);

CREATE TABLE IF NOT EXISTS complaints (
    id INT AUTO_INCREMENT PRIMARY KEY,
    employee_id INT NOT NULL,
    subject VARCHAR(255) NOT NULL,
    complaint TEXT NOT NULL,
    description TEXT,
    status ENUM('open', 'investigating', 'resolved', 'closed') DEFAULT 'open',
    priority ENUM('low', 'medium', 'high', 'critical') DEFAULT 'medium',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(id)
);

CREATE TABLE IF NOT EXISTS ocigoat_seed (version INT PRIMARY KEY);
START TRANSACTION;

-- VULNERABILITY: hardcoded weak credentials
INSERT INTO users (username, password, role, email) VALUES
('admin', 'admin123', 'admin', 'admin@ocigoat.internal'),
('hr_user', 'hr123456', 'hr_manager', 'hr@ocigoat.internal');

-- Employee users
INSERT INTO users (username, password, role, email) VALUES
('jsmith', 'password1', 'employee', 'john.smith@example.com'),
('ajohnson', 'password2', 'employee', 'alice.johnson@example.com'),
('bwilliams', 'password3', 'employee', 'bob.williams@example.com'),
('cbrown', 'password4', 'employee', 'carol.brown@example.com'),
('davis', 'password5', 'employee', 'david.davis@example.com'),
('emiller', 'password6', 'employee', 'emma.miller@example.com'),
('gwilson', 'password7', 'employee', 'george.wilson@example.com'),
('hmoore', 'password8', 'employee', 'helen.moore@example.com'),
('itaylor', 'password9', 'employee', 'ian.taylor@example.com'),
('janderson', 'password10', 'employee', 'julia.anderson@example.com');

-- VULNERABILITY: SSN and bank account stored in plaintext
INSERT INTO employees (user_id, first_name, last_name, email, phone, department, position, salary, hire_date, ssn, bank_account, address) VALUES
(3, 'John', 'Smith', 'john.smith@example.com', '555-0101', 'Engineering', 'Senior Developer', 125000.00, '2019-03-15', '123-45-6789', 'US98BOFA123456789012', '123 Main St, Springfield, IL'),
(4, 'Alice', 'Johnson', 'alice.johnson@example.com', '555-0102', 'HR', 'HR Director', 135000.00, '2018-06-01', '234-56-7890', 'US98BOFA234567890123', '456 Oak Ave, Portland, OR'),
(5, 'Bob', 'Williams', 'bob.williams@example.com', '555-0103', 'Finance', 'Financial Analyst', 95000.00, '2020-01-10', '345-67-8901', 'US98BOFA345678901234', '789 Pine Rd, Austin, TX'),
(6, 'Carol', 'Brown', 'carol.brown@example.com', '555-0104', 'Engineering', 'QA Engineer', 90000.00, '2020-09-22', '456-78-9012', 'US98BOFA456789012345', '321 Elm St, Denver, CO'),
(7, 'David', 'Davis', 'david.davis@example.com', '555-0105', 'Marketing', 'Marketing Manager', 105000.00, '2019-11-05', '567-89-0123', 'US98BOFA567890123456', '654 Maple Dr, Seattle, WA'),
(8, 'Emma', 'Miller', 'emma.miller@example.com', '555-0106', 'Engineering', 'DevOps Engineer', 130000.00, '2018-08-18', '678-90-1234', 'US98BOFA678901234567', '987 Cedar Ln, San Francisco, CA'),
(9, 'George', 'Wilson', 'george.wilson@example.com', '555-0107', 'Sales', 'Sales Director', 140000.00, '2017-04-30', '789-01-2345', 'US98BOFA789012345678', '147 Birch Ct, Chicago, IL'),
(10, 'Helen', 'Moore', 'helen.moore@example.com', '555-0108', 'Finance', 'Accountant', 85000.00, '2021-02-14', '890-12-3456', 'US98BOFA890123456789', '258 Walnut Pl, Boston, MA'),
(11, 'Ian', 'Taylor', 'ian.taylor@example.com', '555-0109', 'IT', 'System Administrator', 110000.00, '2019-07-08', '901-23-4567', 'US98BOFA901234567890', '369 Spruce Way, Miami, FL'),
(12, 'Julia', 'Anderson', 'julia.anderson@example.com', '555-0110', 'Engineering', 'Junior Developer', 75000.00, '2022-01-03', '012-34-5678', 'US98BOFA012345678901', '480 Ash Blvd, Phoenix, AZ');

-- Payslips
INSERT INTO payslips (employee_id, pay_period, gross_pay, tax, insurance, retirement, net_pay) VALUES
(1, '2026-01', 10416.67, 2499.00, 416.67, 833.33, 6667.67),
(1, '2026-02', 10416.67, 2499.00, 416.67, 833.33, 6667.67),
(2, '2026-01', 11250.00, 2812.50, 450.00, 900.00, 7087.50),
(3, '2026-01', 7916.67, 1583.33, 316.67, 633.33, 5383.34),
(4, '2026-01', 7500.00, 1500.00, 300.00, 600.00, 5100.00),
(5, '2026-01', 8750.00, 2187.50, 350.00, 700.00, 5512.50),
(6, '2026-01', 10833.33, 2708.33, 433.33, 866.67, 6825.00),
(7, '2026-01', 11666.67, 2916.67, 466.67, 933.33, 7350.00),
(8, '2026-01', 7083.33, 1416.67, 283.33, 566.67, 4816.66),
(9, '2026-01', 9166.67, 2291.67, 366.67, 733.33, 5775.00),
(10, '2026-01', 6250.00, 937.50, 250.00, 500.00, 4562.50);

-- Leave applications
INSERT INTO leave_applications (employee_id, leave_type, start_date, end_date, status, reason) VALUES
(1, 'vacation', '2026-03-01', '2026-03-05', 'approved', 'Family trip'),
(2, 'sick', '2026-02-10', '2026-02-11', 'approved', 'Flu'),
(3, 'personal', '2026-04-15', '2026-04-16', 'pending', 'Personal matters'),
(5, 'vacation', '2026-06-01', '2026-06-10', 'pending', 'Summer vacation'),
(6, 'sick', '2026-01-20', '2026-01-22', 'approved', 'Surgery recovery'),
(8, 'personal', '2026-05-01', '2026-05-02', 'rejected', 'Overlap with month-end close'),
(9, 'vacation', '2026-07-01', '2026-07-05', 'pending', 'Camping trip'),
(10, 'sick', '2026-02-28', '2026-03-01', 'approved', 'Migraine');

-- Reimbursements
INSERT INTO reimbursements (employee_id, category, amount, description, receipt_path, status) VALUES
(1, 'travel', 1250.00, 'Conference travel - DevOps Summit 2026', 'uploads/receipts/jsmith_travel_2026.pdf', 'approved'),
(3, 'equipment', 500.00, 'External monitor for home office', 'uploads/receipts/bwilliams_monitor.pdf', 'paid'),
(5, 'travel', 750.00, 'Client site visit - Q1 review', 'uploads/receipts/ddavis_travel_q1.pdf', 'pending'),
(6, 'training', 2000.00, 'AWS Solutions Architect certification', 'uploads/receipts/emiller_cert.pdf', 'approved'),
(7, 'meals', 180.00, 'Team lunch - Q4 planning', 'uploads/receipts/gwilson_lunch.pdf', 'paid'),
(9, 'equipment', 150.00, 'Keyboard and mouse', 'uploads/receipts/itaylor_kb.pdf', 'pending');

-- Complaints (VULNERABILITY: stored without sanitization)
INSERT INTO complaints (employee_id, subject, complaint, description, status, priority) VALUES
(4, 'Parking allocation', 'No parking spots available in Building B lot', 'No parking spots available in Building B lot', 'open', 'low'),
(6, 'VPN access issues', 'Unable to connect to VPN from home since last week', 'Unable to connect to VPN from home since last week', 'investigating', 'high'),
(10, 'Onboarding documentation', 'Missing setup guides for new hires in Engineering', 'Missing setup guides for new hires in Engineering', 'resolved', 'medium');

INSERT INTO ocigoat_seed (version) VALUES (1);
COMMIT;
