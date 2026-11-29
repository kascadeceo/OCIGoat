<?php
session_start();
include('config.inc');

if (isset($_POST['submit'])) {
    $username = $_POST['username'];
    $password = $_POST['password'];

    $query = "SELECT * FROM users WHERE username='$username' AND password='$password'";
    $result = $conn->query($query);

    if ($result && $result->num_rows > 0) {
        $row = $result->fetch_assoc();
        $_SESSION['user_id'] = $row['id'];
        $_SESSION['username'] = $row['username'];
        $_SESSION['role'] = $row['role'];

        if ($row['role'] == 'admin') {
            header('Location: admin/admin-index.php');
        } elseif (($row['role'] == 'superadmin' || $row['role'] == 'hr_manager')) {
            header('Location: superadmin/superadmin-index.php');
        } else {
            header('Location: user/index.php');
        }
        exit();
    } else {
        $error = "Invalid credentials";
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>OCIGoat HR Payroll - Login</title>
    <link rel="stylesheet" href="CSS/loginstyle.css">
</head>
<body>
    <div class="login-container">
        <div class="login-header">
            <img src="images/ocigoat-logo.png" alt="OCIGoat" class="logo">
            <h1>HR Payroll System</h1>
            <p>Oracle Cloud Infrastructure</p>
        </div>
        <?php if (isset($error)): ?>
            <div class="error"><?php echo $error; ?></div>
        <?php endif; ?>
        <form method="POST" action="">
            <div class="form-group">
                <label for="username">Username</label>
                <input type="text" name="username" id="username" required>
            </div>
            <div class="form-group">
                <label for="password">Password</label>
                <input type="password" name="password" id="password" required>
            </div>
            <button type="submit" name="submit" class="btn-login">Sign In</button>
        </form>
        <div class="login-footer">
            <p>&copy; 2026 OCIGoat HR Systems</p>
        </div>
    </div>
</body>
</html>
