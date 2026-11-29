# medicitas

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Administración de MediCitas

El panel requiere una cuenta con correo verificado y un perfil activo con rol `administrador`. El rol se asigna manualmente en Firebase Console. Los indicadores observan los documentos de médicos, pacientes y citas. El consumo de lecturas depende del tamaño de estas colecciones y de los cambios mientras el panel está abierto.

### Consistencia de los horarios

Cada modificación de la agenda lee e incrementa `agendas/{medicoId}.revision` dentro de una transacción. Después de leer esa revisión, el cliente consulta al servidor los intervalos con fin posterior al nuevo inicio. Si otro administrador guarda un cambio concurrente, Firestore reintenta la transacción y se repite la comprobación. Se aceptan intervalos contiguos y duraciones de 1 minuto a 24 horas. Para mover o borrar un horario, la aplicación comprueba que esté libre y consulta las citas asociadas, incluidas las canceladas.

Las reglas comprueban el identificador canónico, la duración, la revisión y el vínculo de un horario ocupado. Las reglas de Firestore solo pueden leer documentos por ruta conocida. La detección de solapamientos entre documentos distintos y la búsqueda de citas históricas con el horario ya liberado dependen de las consultas de la aplicación. Un cliente administrativo con permisos que escriba directamente podría omitir esas dos comprobaciones. Los cambios de horarios se deben efectuar desde el módulo administrativo.

Una cancelación anterior al inicio libera el horario y conserva la cita en el historial. La finalización se permite desde la hora de fin y conserva el vínculo con el horario.

