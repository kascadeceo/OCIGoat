<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['leave_id']) && isset($_POST['action'])) {
    $leave_id = $_POST['leave_id'];
    $action = $_POST['action'];
    $status = $action === 'approve' ? 'approved' : 'rejected';
    $conn->query("UPDATE leave_applications SET status='$status' WHERE id=$leave_id");
    $msg = "Leave application #$leave_id has been $status.";
}

$pending = $conn->query("SELECT la.*, e.first_name, e.last_name, e.department FROM leave_applications la JOIN employees e ON la.employee_id = e.id WHERE la.status='pending' ORDER BY la.submitted_at DESC");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Approve Leave - OCIGoat HR</title>
    <link rel="stylesheet" href="../CSS/styles.css">
</head>
<body>
    <div class="sidebar">
        <div class="sidebar-header">
            <img src="../images/ocigoat-logo.png" alt="OCIGoat" class="sidebar-logo">
            <h2>HR Payroll</h2>
        </div>
        <ul class="sidebar-menu">
            <li><a href="admin-index.php">Dashboard</a></li>
            <li><a href="leave-application.php">Leave Applications</a></li>
            <li><a href="leave-approve.php" class="active">Approve Leave</a></li>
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
            <h1>Approve Leave Applications</h1>
        </div>
        <?php if (isset($msg)): ?>
            <div class="success"><?php echo $msg; ?></div>
        <?php endif; ?>
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Employee</th>
                    <th>Department</th>
                    <th>Type</th>
                    <th>From</th>
                    <th>To</th>
                    <th>Reason</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
                <?php while ($row = $pending->fetch_assoc()): ?>
                <tr>
                    <td><?php echo $row['id']; ?></td>
                    <td><?php echo $row['first_name'] . ' ' . $row['last_name']; ?></td>
                    <td><?php echo $row['department']; ?></td>
                    <td><?php echo ucfirst($row['leave_type']); ?></td>
                    <td><?php echo $row['start_date']; ?></td>
                    <td><?php echo $row['end_date']; ?></td>
                    <td><?php echo $row['reason']; ?></td>
                    <td>
                        <form method="POST" style="display:inline">
                            <input type="hidden" name="leave_id" value="<?php echo $row['id']; ?>">
                            <button type="submit" name="action" value="approve" class="btn btn-success btn-sm">Approve</button>
                            <button type="submit" name="action" value="reject" class="btn btn-danger btn-sm">Reject</button>
                        </form>
                    </td>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
