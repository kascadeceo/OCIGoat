<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

$leave = null;
if (isset($_GET['id'])) {
    $id = $_GET['id'];
    $query = "SELECT la.*, e.first_name, e.last_name, e.department, e.position 
              FROM leave_applications la 
              JOIN employees e ON la.employee_id = e.id 
              WHERE la.id = $id";
    $result = $conn->query($query);
    if ($result && $result->num_rows > 0) {
        $leave = $result->fetch_assoc();
    }
}

$all_leaves = $conn->query("SELECT la.*, e.first_name, e.last_name FROM leave_applications la JOIN employees e ON la.employee_id = e.id ORDER BY la.submitted_at DESC");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Leave Applications - OCIGoat HR</title>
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
            <li><a href="leave-application.php" class="active">Leave Applications</a></li>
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
            <h1>Leave Applications</h1>
        </div>
        <div class="search-box">
            <form method="GET">
                <input type="number" name="id" placeholder="Search by Leave ID" value="<?php echo isset($_GET['id']) ? $_GET['id'] : ''; ?>">
                <button type="submit" class="btn">Search</button>
            </form>
        </div>
        <?php if ($leave): ?>
        <div class="detail-card">
            <h3>Leave Application #<?php echo $leave['id']; ?></h3>
            <div class="detail-row"><strong>Employee:</strong> <?php echo $leave['first_name'] . ' ' . $leave['last_name']; ?></div>
            <div class="detail-row"><strong>Department:</strong> <?php echo $leave['department']; ?></div>
            <div class="detail-row"><strong>Position:</strong> <?php echo $leave['position']; ?></div>
            <div class="detail-row"><strong>Type:</strong> <?php echo ucfirst($leave['leave_type']); ?></div>
            <div class="detail-row"><strong>From:</strong> <?php echo $leave['start_date']; ?></div>
            <div class="detail-row"><strong>To:</strong> <?php echo $leave['end_date']; ?></div>
            <div class="detail-row"><strong>Reason:</strong> <?php echo $leave['reason']; ?></div>
            <div class="detail-row"><strong>Status:</strong> <span class="status-<?php echo $leave['status']; ?>"><?php echo ucfirst($leave['status']); ?></span></div>
        </div>
        <?php endif; ?>
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Employee</th>
                    <th>Type</th>
                    <th>From</th>
                    <th>To</th>
                    <th>Status</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
                <?php while ($row = $all_leaves->fetch_assoc()): ?>
                <tr>
                    <td><?php echo $row['id']; ?></td>
                    <td><?php echo $row['first_name'] . ' ' . $row['last_name']; ?></td>
                    <td><?php echo ucfirst($row['leave_type']); ?></td>
                    <td><?php echo $row['start_date']; ?></td>
                    <td><?php echo $row['end_date']; ?></td>
                    <td><span class="status-<?php echo $row['status']; ?>"><?php echo ucfirst($row['status']); ?></span></td>
                    <td><a href="?id=<?php echo $row['id']; ?>" class="btn btn-sm">View</a></td>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
