<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Dashboard - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>HR Payroll</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="admin-index.php" class="active">Dashboard</a></li>
            <li><a href="leave-application.php">Leave Applications</a></li>
            <li><a href="leave-approve.php">Approve Leave</a></li>
            <li><a href="reimbursement.php">Reimbursements</a></li>
            <li><a href="reimbursement-approve.php">Approve Reimbursements</a></li>
            <li><a href="payslips.php">Payslips</a></li>
            <li><a href="complaints.php">Complaints</a></li>
            <li><a href="admin-complaint.php">File Complaint</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header">
            <h1>Admin Dashboard</h1>
            <div class="user-info">Welcome, <?php echo $_SESSION['username']; ?> (Admin)</div>
        </div>
        <div class="dashboard-cards">
            <?php
            $emp_count = $conn->query("SELECT COUNT(*) as c FROM employees")->fetch_assoc()['c'];
            $leave_count = $conn->query("SELECT COUNT(*) as c FROM leave_applications WHERE status='pending'")->fetch_assoc()['c'];
            $reimb_count = $conn->query("SELECT COUNT(*) as c FROM reimbursements WHERE status='pending'")->fetch_assoc()['c'];
            $complaint_count = $conn->query("SELECT COUNT(*) as c FROM complaints WHERE status='open'")->fetch_assoc()['c'];
            ?>
            <div class="card">
                <h3>Employees</h3>
                <p class="card-number"><?php echo $emp_count; ?></p>
            </div>
            <div class="card">
                <h3>Pending Leave</h3>
                <p class="card-number"><?php echo $leave_count; ?></p>
            </div>
            <div class="card">
                <h3>Pending Reimbursements</h3>
                <p class="card-number"><?php echo $reimb_count; ?></p>
            </div>
            <div class="card">
                <h3>Open Complaints</h3>
                <p class="card-number"><?php echo $complaint_count; ?></p>
            </div>
        </div>
    </div>
</body>
</html>
