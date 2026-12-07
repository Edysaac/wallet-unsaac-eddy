const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, getDoc, Timestamp, serverTimestamp } = require('firebase/firestore');

async function main() {
  const [host, port] = (process.env.FIRESTORE_EMULATOR_HOST || '127.0.0.1:8088').split(':');
  const environment = await initializeTestEnvironment({
    projectId: 'demo-wallet-audit',
    firestore: { host, port: Number(port), rules: fs.readFileSync(path.resolve(__dirname, '../../firestore.rules'), 'utf8') },
  });
  let passed = 0;
  async function check(label, operation) {
    await operation();
    passed += 1;
    console.log(`APROBADA: ${label}`);
  }
  try {
    await environment.clearFirestore();
    const ownerDb = environment.authenticatedContext('owner').firestore();
    const otherDb = environment.authenticatedContext('other').firestore();
    const reference = doc(ownerDb, 'users/owner/transactions/audit');
    const base = { title: 'Beca', category: 'Estudios', amount: 150, type: 'income', date: Timestamp.now(), deletedAt: null };
    await check('creación válida con autor y fechas del servidor', () => assertSucceeds(setDoc(reference, {
      ...base, createdBy: 'owner', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    })));
    await check('edición válida conserva creación y autor', () => assertSucceeds(updateDoc(reference, {
      title: 'Beca editada', updatedAt: serverTimestamp(),
    })));
    await check('rechaza monto negativo sin alterar auditoría', () => assertFails(updateDoc(reference, {
      amount: -1, updatedAt: serverTimestamp(),
    })));
    await check('rechaza tipo desconocido sin alterar auditoría', () => assertFails(updateDoc(reference, {
      type: 'unknown', updatedAt: serverTimestamp(),
    })));
    await check('rechaza falsificar createdBy con los demás campos válidos', () => assertFails(updateDoc(reference, {
      createdBy: 'other', updatedAt: serverTimestamp(),
    })));
    await check('rechaza cambiar createdAt con los demás campos válidos', () => assertFails(updateDoc(reference, {
      createdAt: Timestamp.fromMillis(0), updatedAt: serverTimestamp(),
    })));
    await check('rechaza updatedAt que no sea la fecha del servidor', () => assertFails(updateDoc(reference, {
      updatedAt: Timestamp.fromMillis(0),
    })));
    await check('rechaza lectura de otro usuario autenticado', () => assertFails(getDoc(doc(otherDb, reference.path))));
    await check('borrado lógico conserva documento y auditoría', async () => {
      const before = (await getDoc(reference)).data();
      await assertSucceeds(updateDoc(reference, { deletedAt: Timestamp.now(), updatedAt: serverTimestamp() }));
      const after = (await getDoc(reference)).data();
      if (after.createdBy !== before.createdBy || !after.createdAt.isEqual(before.createdAt) || !after.deletedAt) {
        throw new Error('La auditoría cambió o el documento se perdió');
      }
    });
    await check('rechaza restaurar el movimiento de otro usuario', () => assertFails(updateDoc(doc(otherDb, reference.path), {
      deletedAt: null, updatedAt: serverTimestamp(),
    })));
    await check('restaurar conserva ID, creacion y autor', async () => {
      const before = (await getDoc(reference)).data();
      await assertSucceeds(updateDoc(reference, { deletedAt: null, updatedAt: serverTimestamp() }));
      const after = (await getDoc(reference)).data();
      if (after.deletedAt !== null || after.createdBy !== before.createdBy || !after.createdAt.isEqual(before.createdAt)) {
        throw new Error('La restauracion no preserva la auditoria');
      }
    });
    const legacy = doc(ownerDb, 'users/owner/transactions/legacy');
    await environment.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), legacy.path), base);
    });
    await check('migra auditoría de documento antiguo mediante su dueño', () => assertSucceeds(updateDoc(legacy, {
      createdBy: 'owner', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    })));
    console.log(`RESULTADO: ${passed}/12 pruebas de reglas aprobadas (emulador local).`);
  } finally {
    await environment.cleanup();
  }
}
main().catch((error) => { console.error(error.message); process.exitCode = 1; });
