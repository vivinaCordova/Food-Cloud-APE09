// Solo para una instalación vacía. Ejecutar por localhost con mongosh.
const admin = db.getSiblingDB('admin');
const rootPassword = process.env.BOOT_ADMIN || passwordPrompt();
const appPassword = process.env.BOOT_APP || passwordPrompt();
if (!/^[a-f0-9]{64}$/.test(appPassword) || rootPassword.length < 32 || rootPassword === appPassword)
  throw new Error('Se requieren dos secretos independientes. Aplicación en hex de 64 caracteres.');
admin.createUser({user: 'operator', pwd: rootPassword, roles: ['root']});
admin.auth('operator', rootPassword);
db.getSiblingDB('skydish').createUser({user:'skydish', pwd:appPassword,
  roles:[{role:'readWrite', db:'skydish'}]});
