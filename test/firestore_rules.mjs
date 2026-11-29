import assert from 'node:assert/strict';

// Run with Firebase emulators:exec --only auth,firestore and a demo project.
const project = process.env.GCLOUD_PROJECT;
const firestore = process.env.FIRESTORE_EMULATOR_HOST;
const auth = process.env.FIREBASE_AUTH_EMULATOR_HOST;
const local = /^(127\.0\.0\.1|localhost):\d+$/;
assert.ok(project?.startsWith('demo-') && local.test(firestore) && local.test(auth),
  'Esta prueba requiere emuladores locales y un ID demo.');

const db = 'projects/' + project + '/databases/(default)/documents';
const base = 'http://' + firestore + '/v1/' + db;
const authBase = 'http://' + auth;
const runId = Date.now().toString(36);

async function request(url, { token, body, method = body ? 'POST' : 'GET' } = {}) {
  const response = await fetch(url, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: 'Bearer ' + token } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  return { status: response.status, data: await response.json() };
}

async function authCall(action, body) {
  const result = await request(authBase + '/identitytoolkit.googleapis.com/v1/accounts:' + action + '?key=local', { body });
  assert.equal(result.status, 200, JSON.stringify(result.data));
  return result.data;
}

async function createUser(label) {
  const email = label + '-' + runId + '@example.test';
  const password = 'Rules-test-123';
  const registration = await authCall('signUp', { email, password, returnSecureToken: true });
  await authCall('sendOobCode', { requestType: 'VERIFY_EMAIL', idToken: registration.idToken });
  const codes = await request(authBase + '/emulator/v1/projects/' + project + '/oobCodes');
  assert.equal(codes.status, 200, JSON.stringify(codes.data));
  const verification = codes.data.oobCodes.find((record) => record.email === email);
  assert.ok(verification);
  await authCall('update', { oobCode: verification.oobCode });
  const session = await authCall('signInWithPassword', { email, password, returnSecureToken: true });
  return { uid: session.localId, email, token: session.idToken, unverified: registration.idToken, name: 'Paciente de prueba' };
}

function fields(data) {
  return Object.fromEntries(Object.entries(data).map(([key, value]) => [
    key, value instanceof Date ? { timestampValue: value.toISOString() } :
      value === null ? { nullValue: null } :
      typeof value === 'boolean' ? { booleanValue: value } : { stringValue: value },
  ]));
}

async function expectStatus(expected, promise) {
  const result = await promise;
  assert.equal(result.status, expected, JSON.stringify(result.data));
  return result.data;
}

function save(path, data) {
  return expectStatus(200, request(base + '/' + path, {
    token: 'owner', method: 'PATCH', body: { fields: fields(data) },
  }));
}

function patch(path, data) {
  return {
    update: { name: db + '/' + path, fields: fields(data) },
    updateMask: { fieldPaths: Object.keys(data) },
    currentDocument: { exists: true },
  };
}

function commit(token, writes) {
  return request(base + ':commit', { token, body: { writes } });
}

const [patient, other] = await Promise.all([createUser('patient'), createUser('other')]);
for (const user of [patient, other]) {
  await save('usuarios/' + user.uid, {
    uid: user.uid, nombre: user.name, correo: user.email, telefono: '',
    rol: 'paciente', activo: true, fechaCreacion: new Date(),
  });
}
const doctorId = 'medico-' + runId;
const doctorPath = 'medicos/' + doctorId;
const starts = new Date((Math.floor(Date.now() / 60000) + 60) * 60000);
const ends = new Date(starts.valueOf() + 1800000);
const slotId = String(starts.valueOf());
const slotPath = doctorPath + '/horarios/' + slotId;
const alternateSlot = doctorPath + '/horarios/duplicado';
const doctor = { nombre: 'Profesional de prueba', especialidad: 'Consulta general', activo: true };
await save(doctorPath, doctor);
await save(slotPath, { fecha: starts, fin: ends, citaId: null });
await save(alternateSlot, { fecha: starts, fin: ends, citaId: null });

function reservation(user, id, schedule = slotId) {
  return {
    update: { name: db + '/citas/' + id, fields: fields({
      id, pacienteId: user.uid, pacienteNombre: user.name,
      medicoId: doctorId, medicoNombre: doctor.nombre, especialidad: doctor.especialidad,
      fecha: starts, fin: ends, horario: schedule, estado: 'reservada',
    }) },
    updateTransforms: [{ fieldPath: 'fechaCreacion', setToServerValue: 'REQUEST_TIME' }],
    currentDocument: { exists: false },
  };
}

function reserve(user, id) {
  return commit(user.token, [reservation(user, id), patch(slotPath, { citaId: id })]);
}

await expectStatus(403, request(base + '/' + doctorPath));
await expectStatus(403, request(base + '/' + doctorPath, { token: patient.unverified }));
await expectStatus(200, request(base + '/' + slotPath, { token: patient.token }));

const first = runId + '-1';
const second = runId + '-2';
await expectStatus(403, commit(patient.token, [reservation(patient, first)]));
await expectStatus(403, commit(patient.token, [patch(slotPath, { citaId: first })]));
await expectStatus(403, commit(patient.token, [
  reservation(patient, first, 'duplicado'), patch(alternateSlot, { citaId: first }),
]));

const races = await Promise.all([reserve(patient, first), reserve(other, second)]);
assert.deepEqual(races.map((result) => result.status).sort(), [200, 403], JSON.stringify(races));
const [winner, loser, reservedId, rejectedId] = races[0].status === 200
  ? [patient, other, first, second] : [other, patient, second, first];
const reservedPath = 'citas/' + reservedId;
await expectStatus(200, request(base + '/' + reservedPath, { token: winner.token }));
await expectStatus(403, request(base + '/' + reservedPath, { token: loser.token }));
await expectStatus(403, reserve(winner, rejectedId));
await expectStatus(403, commit(loser.token, [
  patch(reservedPath, { estado: 'cancelada' }), patch(slotPath, { citaId: null }),
]));
await expectStatus(403, commit(winner.token, [patch(reservedPath, { estado: 'cancelada' })]));
await expectStatus(200, commit(winner.token, [
  patch(reservedPath, { estado: 'cancelada' }), patch(slotPath, { citaId: null }),
]));
await expectStatus(200, reserve(loser, rejectedId));
await expectStatus(200, commit(winner.token, [patch('usuarios/' + winner.uid, { telefono: '+52 555 000 0000' })]));
await expectStatus(403, commit(winner.token, [patch('usuarios/' + winner.uid, { rol: 'administrador' })]));
console.log('Reglas verificadas: acceso, reserva atómica, concurrencia, cancelación y perfil.');
const admin = await createUser('admin');
const adminProfile = { uid: admin.uid, nombre: admin.name, correo: admin.email,
  telefono: '', rol: 'administrador', activo: true, fechaCreacion: new Date() };
await save('usuarios/' + admin.uid, adminProfile);
const newDoctor = 'admin-' + runId;
const path = 'medicos/' + newDoctor;
const createDoctor = { update: { name: db + '/' + path, fields: fields({
  ...doctor, descripcion: '', experiencia: '', destacado: false, valoracion: null,
}) } };
await expectStatus(403, commit(patient.token,[createDoctor]));
await expectStatus(403, commit(admin.unverified,[createDoctor]));
await expectStatus(200, commit(admin.token,[createDoctor]));
await expectStatus(200, commit(admin.token,[patch(path,{destacado:true,especialidad:'Especialidad de prueba'})]));
await expectStatus(403, commit(admin.token,[patch(path,{rol:'administrador'})]));
const newSlot=path+'/horarios/'+slotId;
const revision={ update:{name:db+'/agendas/'+newDoctor,fields:{revision:{integerValue:'1'}}}};
const slotWrite={update:{name:db+'/'+newSlot,fields:fields({fecha:starts,fin:ends,citaId:null})}};
await expectStatus(403,commit(admin.token,[slotWrite]));
await expectStatus(403,commit(patient.token,[revision,slotWrite]));
await expectStatus(200,commit(admin.token,[revision,slotWrite]));
const activePath='citas/'+rejectedId;
await expectStatus(403,commit(admin.token,[patch(activePath,{estado:'finalizada'})]));
await expectStatus(403,commit(admin.token,[{delete:db+'/'+slotPath}]));
await expectStatus(200,commit(admin.token,[patch(activePath,{estado:'cancelada'}),patch(slotPath,{citaId:null})]));
const pastStart=new Date(starts.valueOf()-86400000);
const pastEnd=new Date(ends.valueOf()-86400000);
const pastId=String(pastStart.valueOf());
const pastVisit=runId+'-past';
await save(doctorPath+'/horarios/'+pastId,{fecha:pastStart,fin:pastEnd,citaId:pastVisit});
await save('citas/'+pastVisit,{medicoId:doctorId,horario:pastId,fecha:pastStart,fin:pastEnd,estado:'reservada',pacienteId:winner.uid});
await expectStatus(200,commit(admin.token,[patch('citas/'+pastVisit,{estado:'finalizada'})]));
await expectStatus(403,commit(admin.token,[patch('usuarios/'+winner.uid,{correo:'otro@example.test'})]));
await expectStatus(200,commit(admin.token,[patch('usuarios/'+winner.uid,{activo:false})]));
await expectStatus(403,request(base+'/'+doctorPath,{token:winner.token}));
await expectStatus(200,commit(admin.token,[patch('usuarios/'+winner.uid,{activo:true})]));
await save('usuarios/'+admin.uid,{...adminProfile,activo:false});
await expectStatus(403,commit(admin.token,[patch(path,{activo:false})]));
console.log('Permisos y operaciones administrativas verificados.');

