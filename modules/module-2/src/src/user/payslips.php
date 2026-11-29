<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

$user_id = $_SESSION['user_id'];
$employee = $conn->query("SELECT id FROM employees WHERE user_id = $user_id")->fetch_assoc();
$employee_id = $employee['id'];

$result = $conn->query("SELECT * FROM payslips WHERE employee_id = $employee_id ORDER BY generated_at DESC");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>My Payslips - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>HR Payroll</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="index.php">Dashboard</a></li>
            <li><a href="leave-application.php">Apply Leave</a></li>
            <li><a href="payslips.php" class="active">Payslips</a></li>
            <li><a href="reimbursement.php">Reimbursement</a></li>
            <li><a href="complaints.php">Complaints</a></li>
            <li><a href="complaint-apply.php">File Complaint</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header"><h1>My Payslips</h1></div>
        <table class="data-table">
            <thead>
                <tr>
                    <th>Period</th>
                    <th>Gross Pay</th>
                    <th>Tax</th>
                    <th>Insurance</th>
                    <th>Retirement</th>
                    <th>Net Pay</th>
                </tr>
            </thead>
            <tbody>
                <?php while ($row = $result->fetch_assoc()): ?>
                <tr>
                    <td><?php echo $row['pay_period']; ?></td>
                    <td>$<?php echo number_format($row['gross_pay'], 2); ?></td>
                    <td>$<?php echo number_format($row['tax'], 2); ?></td>
                    <td>$<?php echo number_format($row['insurance'], 2); ?></td>
                    <td>$<?php echo number_format($row['retirement'], 2); ?></td>
                    <td>$<?php echo number_format($row['net_pay'], 2); ?></td>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
