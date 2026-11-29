<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $user_id = $_POST['user_id'];
    $role = $_POST['role'];
    $email = $_POST['email'];

    $conn->query("UPDATE users SET role='$role', email='$email' WHERE id=$user_id");
    $success = "User #$user_id updated.";
}

$users = $conn->query("SELECT * FROM users ORDER BY id");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Update User - OCIGoat HR</title>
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
            <li><a href="updateuser.php" class="active">Update User</a></li>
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
        <div class="header"><h1>Update User</h1></div>
        <?php if (isset($success)): ?>
            <div class="success"><?php echo $success; ?></div>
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
                    <form method="POST">
                        <td><input type="hidden" name="user_id" value="<?php echo $row['id']; ?>"><?php echo $row['id']; ?></td>
                        <td><?php echo $row['username']; ?></td>
                        <td>
                            <select name="role">
                                <option value="employee" <?php echo $row['role']=='employee'?'selected':''; ?>>Employee</option>
                                <option value="admin" <?php echo $row['role']=='admin'?'selected':''; ?>>Admin</option>
                                <option value="hr_manager" <?php echo $row['role']=='hr_manager'?'selected':''; ?>>HR Manager</option>
                            </select>
                        </td>
                        <td><input type="email" name="email" value="<?php echo $row['email']; ?>"></td>
                        <td><button type="submit" class="btn btn-sm">Update</button></td>
                    </form>
                </tr>
                <?php endwhile; ?>
            </tbody>
        </table>
    </div>
</body>
</html>
