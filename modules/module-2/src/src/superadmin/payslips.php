<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

$result = $conn->query("SELECT p.*, e.first_name, e.last_name FROM payslips p JOIN employees e ON p.employee_id = e.id ORDER BY p.generated_at DESC");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Payslips - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>Super Admin</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="superadmin-index.php">Dashboard</a></li>
            <li><a href="adduser.php">Add User</a></li>
            <li><a href="deleteuser.php">Delete User</a></li>
            <li><a href="updateuser.php">Update User</a></li>
            <li><a href="user-settings.php">User Settings</a></li>
            <li><a href="leave-application.php">Leave Management</a></li>
            <li><a href="leave-approve-super.php">Approve Leave</a></li>
            <li><a href="payslips.php" class="active">Payslips</a></li>
            <li><a href="reimbursement.php">Reimbursements</a></li>
            <li><a href="reimbursement-approve-super.php">Approve Reimbursements</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header"><h1>All Payslips</h1></div>
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Employee</th>
                    <th>Period</th>
                    <th>Gross</th>
                    <th>Tax</th>
                    <th>Net</th>
                </tr>
            </thead>
            <tbody>
                <?php while ($row = $result->fetch_assoc()): ?>
                <tr>
                    <td><?php echo $row['id']; ?></td>
                    <td><?php echo $row['first_name'] . ' ' . $row['last_name']; ?></td>
                    <td><?php echo $row['pay_period']; ?></td>
                    <td>$<?php echo number_format($row['gross_pay'], 2); ?></td>
                    <td>$<?php echo number_format($row['tax'], 2); ?></td>
                    <td>$<?php echo number_format($row['net_pay'], 2); ?></td>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
