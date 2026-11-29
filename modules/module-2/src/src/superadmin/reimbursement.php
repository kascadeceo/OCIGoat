<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $employee_id = $_POST['employee_id'];
    $category = $_POST['category'];
    $amount = $_POST['amount'];
    $description = $_POST['description'];

    $upload_path = '';
    if (isset($_FILES['receipt']) && $_FILES['receipt']['name']) {
        $file_name = $_FILES['receipt']['name'];
        $file_tmp = $_FILES['receipt']['tmp_name'];
        $upload_path = '../admin/uploads/' . $file_name;
        move_uploaded_file($file_tmp, $upload_path);
    }

    $query = "INSERT INTO reimbursements (employee_id, category, amount, description, receipt_path, status) 
              VALUES ('$employee_id', '$category', '$amount', '$description', '$upload_path', 'pending')";
    $conn->query($query);
    $success = "Reimbursement submitted.";
}

$employees = $conn->query("SELECT e.id, e.first_name, e.last_name FROM employees e ORDER BY e.last_name");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Reimbursements - OCIGoat HR</title>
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
            <li><a href="payslips.php">Payslips</a></li>
            <li><a href="reimbursement.php" class="active">Reimbursements</a></li>
            <li><a href="reimbursement-approve-super.php">Approve Reimbursements</a></li>
            <li><a href="../logout.php">Logout</a></li>
        </ul>
    </div>
    <div class="main-content">
        <div class="header"><h1>Submit Reimbursement</h1></div>
        <?php if (isset($success)): ?>
            <div class="success"><?php echo $success; ?></div>
        <?php endif; ?>
        <form method="POST" enctype="multipart/form-data" class="form-card">
            <div class="form-group">
                <label>Employee</label>
                <select name="employee_id" required>
                    <option value="">Select Employee</option>
                    <?php while ($emp = $employees->fetch_assoc()): ?>
                    <option value="<?php echo $emp['id']; ?>"><?php echo $emp['first_name'] . ' ' . $emp['last_name']; ?></option>
                    <?php endwhile; ?>
                </select>
            </div>
            <div class="form-group">
                <label>Category</label>
                <select name="category" required>
                    <option value="travel">Travel</option>
                    <option value="equipment">Equipment</option>
                    <option value="training">Training</option>
                    <option value="meals">Meals</option>
                    <option value="other">Other</option>
                </select>
            </div>
            <div class="form-group">
                <label>Amount ($)</label>
                <input type="number" step="0.01" name="amount" required>
            </div>
            <div class="form-group">
                <label>Description</label>
                <textarea name="description" rows="3" required></textarea>
            </div>
            <div class="form-group">
                <label>Upload Receipt</label>
                <input type="file" name="receipt">
                <small>Any file type accepted</small>
            </div>
            <button type="submit" class="btn">Submit</button>
        </form>
    </div>
</body>
</html>
