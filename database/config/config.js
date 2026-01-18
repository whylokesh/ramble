require('dotenv').config();

module.exports = {
    development: {
        username: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        database: process.env.DB_DATABASE,
        host: process.env.DB_HOST,
        port: process.env.DB_PORT,
        dialect: 'mysql',
        seederStorage: 'sequelize',
        seederStorageTableName: 'SequelizeData',
    },
    test: {
        username: process.env.DB_USER,
        password: process.env.DB_PASSWORD,
        database: process.env.DB_DATABASE_TEST || 'database_test',
        host: process.env.DB_HOST,
        dialect: 'mysql',
        seederStorage: 'sequelize',
        seederStorageTableName: 'SequelizeData',
    },
    production: {
        // If Dokploy provides a full URL (mysql://...), use it directly
        use_env_variable: process.env.DATABASE_URL ? 'DATABASE_URL' : (process.env.MYSQL_URL ? 'MYSQL_URL' : null),
        username: process.env.DB_USERNAME_PROD || process.env.DB_USER || process.env.MYSQL_USER || 'root',
        password: process.env.DB_PASSWORD_PROD || process.env.DB_PASSWORD || process.env.MYSQL_PASSWORD || process.env.MYSQL_ROOT_PASSWORD,
        database: process.env.DB_DATABASE_PROD || process.env.DB_DATABASE || process.env.MYSQL_DATABASE,
        host: process.env.DB_HOST_PROD || process.env.DB_HOST || 'localhost',
        port: process.env.DB_PORT_PROD || process.env.DB_PORT || 3306,
        dialect: 'mysql',
        seederStorage: 'sequelize',
        seederStorageTableName: 'SequelizeData',
    },
};
