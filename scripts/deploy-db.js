const { execSync } = require('child_process');

console.log('🚀 Starting Database Deployment...');

try {
    // 1. Run Migrations
    console.log('📦 Running Migrations...');
    execSync('npx sequelize-cli db:migrate', { stdio: 'inherit' });
    console.log('✅ Migrations completed.');

    // 2. Run Seeders
    // Because we set "seederStorage: 'sequelize'" in config.js, 
    // this will checks the 'SequelizeData' table and ONLY run seeders that haven't run yet.
    console.log('🌱 Running Seeders...');
    execSync('npx sequelize-cli db:seed:all', { stdio: 'inherit' });
    console.log('✅ Seeders completed.');

    console.log('🎉 Database Deployment Successful!');
    process.exit(0);
} catch (error) {
    console.error('❌ Database Deployment Failed:', error.message);
    process.exit(1);
}
