<?php
session_start();
include('../config.inc');

if (!isset($_SESSION['user_id'])) {
    header('Location: ../login.php');
    exit();
}

if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $user_id = $_SESSION['user_id'];
    $employee = $conn->query("SELECT id FROM employees WHERE user_id = $user_id")->fetch_assoc();
    $employee_id = $employee['id'];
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
    $success = "Reimbursement submitted successfully.";
}

$reimbursements = $conn->query("SELECT * FROM reimbursements WHERE employee_id = " . ($employee['id'] ?? 0) . " ORDER BY submitted_at DESC");
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Reimbursement - OCIGoat HR</title>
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
            <li><a href="payslips.php">Payslips</a></li>
            <li><a href="reimbursement.php" class="active">Reimbursement</a></li>
            <li><a href="complaints.php">Complaints</a></li>
            <li><a href="complaint-apply.php">File Complaint</a></li>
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
