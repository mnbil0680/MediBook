<!DOCTYPE html>
<html>
<head>
    <title>Clinic Login</title>
    <link rel="stylesheet" href="css/style.css">
</head>
<body>

    <div class="login-container">
        <h1>Clinic Management System</h1>

        <form action="login" method="POST">

            <input
                type="email"
                name="email"
                placeholder="Email Address"
                required
            >

            <input
                type="password"
                name="password"
                placeholder="Password"
                required
            >

            <button type="submit">Login</button>

        </form>
    </div>

</body>
</html>