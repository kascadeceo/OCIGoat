<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

$user_id = $_SESSION['user_id'];
$employee = $conn->query("SELECT e.* FROM employees e WHERE e.user_id = $user_id")->fetch_assoc();
$employee_id = $employee ? $employee['id'] : 0;

$leave_count = $conn->query("SELECT COUNT(*) as c FROM leave_applications WHERE employee_id=$employee_id")->fetch_assoc()['c'];
$reimb_count = $conn->query("SELECT COUNT(*) as c FROM reimbursements WHERE employee_id=$employee_id")->fetch_assoc()['c'];
$pending_leaves = $conn->query("SELECT COUNT(*) as c FROM leave_applications WHERE employee_id=$employee_id AND status='pending'")->fetch_assoc()['c'];
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Employee Dashboard - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>HR Payroll</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="index.php" class="active">Dashboard</a></li>
            <li><a href="leave-application.php">Apply Leave</a></li>
            <li><a href="payslips.php">Payslips</a></li>
            <li><a href="reimbursement.php">Reimbursement</a></li>
            <li><a href="complaints.php">Complaints</a></li>
            <li><a href="complaint-apply.php">File Complaint</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header">
            <h1>Employee Dashboard</h1>
            <div class="user-info">Welcome, <?php echo $_SESSION['username']; ?></div>
        </div>
        <div class="dashboard-cards">
            <div class="card">
                <h3>Total Leave Applications</h3>
                <p class="card-number"><?php echo $leave_count; ?></p>
            </div>
            <div class="card">
                <h3>Pending Leaves</h3>
                <p class="card-number"><?php echo $pending_leaves; ?></p>
            </div>
            <div class="card">
                <h3>Reimbursements</h3>
                <p class="card-number"><?php echo $reimb_count; ?></p>
            </div>
        </div>
    </div>
</body>
</html>
