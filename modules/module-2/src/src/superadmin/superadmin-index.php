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
    <title>Super Admin Dashboard - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>Super Admin</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="superadmin-index.php" class="active">Dashboard</a></li>
            <li><a href="adduser.php">Add User</a></li>
            <li><a href="deleteuser.php">Delete User</a></li>
            <li><a href="updateuser.php">Update User</a></li>
            <li><a href="user-settings.php">User Settings</a></li>
            <li><a href="leave-application.php">Leave Management</a></li>
            <li><a href="leave-approve-super.php">Approve Leave</a></li>
            <li><a href="payslips.php">Payslips</a></li>
            <li><a href="reimbursement.php">Reimbursements</a></li>
            <li><a href="reimbursement-approve-super.php">Approve Reimbursements</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header">
            <h1>Super Admin Dashboard</h1>
            <div class="user-info">Welcome, <?php echo $_SESSION['username']; ?> (Super Admin)</div>
        </div>
        <div class="dashboard-cards">
            <?php
            $user_count = $conn->query("SELECT COUNT(*) as c FROM users")->fetch_assoc()['c'];
            $emp_count = $conn->query("SELECT COUNT(*) as c FROM employees")->fetch_assoc()['c'];
            $leave_count = $conn->query("SELECT COUNT(*) as c FROM leave_applications WHERE status='pending'")->fetch_assoc()['c'];
            $reimb_count = $conn->query("SELECT COUNT(*) as c FROM reimbursements WHERE status='pending'")->fetch_assoc()['c'];
            ?>
            <div class="card">
                <h3>Total Users</h3>
                <p class="card-number"><?php echo $user_count; ?></p>
            </div>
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
        </div>
    </div>
</body>
</html>
