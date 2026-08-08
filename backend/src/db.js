const { PrismaClient } = require('@prisma/client');

// Une seule instance partagée dans toute l'app (bonne pratique Prisma).
const prisma = new PrismaClient();

module.exports = prisma;
