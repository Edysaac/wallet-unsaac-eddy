const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, getDoc, Timestamp, serverTimestamp } = require('firebase/firestore');

async function main() {
  const endpoint = process.env.FIRESTORE_EMULATOR_HOST || '';
  if (!/^(127\.0\.0\.1|localhost):\d+$/.test(endpoint)) {
    throw new Error('FIRESTORE_EMULATOR_HOST debe indicar localhost o 127.0.0.1 y un puerto. No se permite producción.');
  }
  const [host, port] = endpoint.split(':');
  if (Number(port) < 1 || Number(port) > 65535) throw new Error('Puerto local inválido.');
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
    const anonymousDb = environment.unauthenticatedContext().firestore();
    const reference = doc(ownerDb, 'users/owner/transactions/audit');
    const base = { title: 'Beca', category: 'Estudios', amount: 150, type: 'income', date: Timestamp.now(), deletedAt: null };
    await check('creación válida con autor y fechas del servidor', () => assertSucceeds(setDoc(reference, {
      ...base, createdBy: 'owner', createdAt: serverTimestamp(), updatedAt: serverTimestamp(),
    })));
    await check('lectura propia permitida devuelve el documento esperado', async () => {
      const snapshot = await assertSucceeds(getDoc(reference));
      assert.equal(snapshot.exists(), true);
      assert.equal(snapshot.data().title, base.title);
      assert.equal(snapshot.data().amount, base.amount);
    });
    await check('rechaza lectura sin autenticar', () => assertFails(getDoc(doc(anonymousDb, reference.path))));
    const validCreate = () => ({ ...base, createdBy: 'owner', createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
    await check('rechaza creación sin autenticar', () => assertFails(setDoc(doc(anonymousDb, 'users/owner/transactions/anonymous'), validCreate())));
    await check('rechaza creación ajena aun con datos y autor del solicitante válidos', () => assertFails(setDoc(doc(otherDb, 'users/owner/transactions/foreign'), {
      ...validCreate(), createdBy: 'other',
    })));
    await check('rechaza campo obligatorio ausente con auditoría válida', () => {
      const invalid = validCreate();
      delete invalid.category;
      return assertFails(setDoc(doc(ownerDb, 'users/owner/transactions/missing'), invalid));
    });
    await check('rechaza campo adicional con los demás campos válidos', () => assertFails(setDoc(doc(ownerDb, 'users/owner/transactions/extra'), {
      ...validCreate(), admin: true,
    })));
    await check('rechaza monto cero con auditoría válida', () => assertFails(setDoc(doc(ownerDb, 'users/owner/transactions/zero'), {
      ...validCreate(), amount: 0,
    })));
    await check('rechaza título vacío con auditoría válida', () => assertFails(setDoc(doc(ownerDb, 'users/owner/transactions/empty'), {
      ...validCreate(), title: '',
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
    assert.equal(passed, 20);
    console.log(`RESULTADO: ${passed}/20 pruebas de reglas aprobadas (emulador local, proyecto demo-wallet-audit).`);
  } finally {
    await environment.cleanup();
  }
}
main().catch((error) => { console.error(error.message); process.exitCode = 1; });
