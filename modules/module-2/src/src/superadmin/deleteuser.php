<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

if (isset($_GET['id'])) {
    $id = $_GET['id'];
    $conn->query("DELETE FROM users WHERE id = $id");
    $msg = "User #$id deleted.";
}

$users = $conn->query("SELECT * FROM users ORDER BY id");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Delete User - OCIGoat HR</title>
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
            <li><a href="deleteuser.php" class="active">Delete User</a></li>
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
        <div class="header"><h1>Delete User</h1></div>
        <?php if (isset($msg)): ?>
            <div class="success"><?php echo $msg; ?></div>
        <?php endif; ?>
        <table class="data-table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Username</th>
                    <th>Role</th>
                    <th>Email</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
                <?php while ($row = $users->fetch_assoc()): ?>
                <tr>
                    <td><?php echo $row['id']; ?></td>
                    <td><?php echo $row['username']; ?></td>
                    <td><?php echo $row['role']; ?></td>
                    <td><?php echo $row['email']; ?></td>
                    <td><a href="?id=<?php echo $row['id']; ?>" class="btn btn-danger btn-sm" onclick="return confirm('Delete this user?')">Delete</a></td>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
