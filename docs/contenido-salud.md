# Contenido de salud y límites de esta versión

La aplicación es una versión de desarrollo para pruebas con datos ficticios. Las recomendaciones clínicas, las traducciones y la experiencia deben ser revisadas con profesionales de salud y hablantes de quechua de Abancay antes de su uso asistencial.

## Fuentes de referencia

- [MINSA: Rotafolio para el cuidado de la gestante](https://bvs.minsa.gob.pe/local/MINSA/7469.pdf): señales de peligro y necesidad de acudir al establecimiento de salud.
- [Instituto Nacional Materno Perinatal: guías de obstetricia y perinatología](https://www.inmp.gob.pe/uploads/file/Revistas/Guias%20de%20Practica%20Clinica%20y%20de%20procedimientos%20en%20Obstetricia%20y%20Perinatologia%20del%202018.pdf): signos y síntomas de alarma.
- [MINSA: controles prenatales](https://www.gob.pe/institucion/minsa/noticias/1401108-tu-bebe-crece-dia-a-dia-acompana-su-desarrollo-con-tus-controles-prenatales).
- [MINSA: norma de prevención y control de anemia](https://cdn.www.gob.pe/uploads/document/file/6166763/5440166-resolucion-ministerial-n-251-2024-minsa.pdf?v=1712758346): contenidos técnicos de alimentación de la gestante.
- [Estado peruano: teléfonos de emergencia](https://www.gob.pe/547-telefonos-de-emergencia): línea 113 para orientación. La disponibilidad del 106 en Apurímac debe verificarse localmente; por eso no se asigna automáticamente un número de ambulancia.
- [NHS: calculadora de fecha probable de parto](https://www.nhs.uk/pregnancy/finding-out/due-date-calculator/): estimación desde el primer día de la última menstruación; la fecha debe confirmarse durante el control prenatal.
- [OMS: señales de alerta durante el embarazo](https://www.who.int/campaigns/world-health-day/2025/key-messages): orientación para buscar atención ante señales de alarma.
- [MINSA: signos de alarma en el embarazo y el puerperio](https://www.gob.pe/40175) y [claves para la lactancia materna](https://www.gob.pe/25548-claves-para-una-lactancia-materna-exitosa): referencias de las nuevas fichas educativas.
- [Directorio del Estado peruano, Apurímac](https://www.gob.pe/establecimientosdesalud?sheet=21): nombre, dirección y teléfono publicado como central del hospital regional de Abancay, revisados el 7 de diciembre de 2026. Se muestra como central del hospital y los contactos de emergencia configurados conservan su propia etiqueta.

La fecha probable usa 280 días desde la última menstruación, como aproximación para un ciclo de 28 días; no sustituye la evaluación ni la ecografía. Si se reporta una de las señales que ya consulta la encuesta, se muestra la orientación de atención inmediata sin esperar las demás preguntas. La encuesta no diagnostica ni descarta complicaciones. El flujo y el contenido en quechua requieren validación clínica y lingüística local.

## Pendiente antes de uso real

- Validación clínica del cuestionario, todas las recomendaciones, el cálculo de edad gestacional y la fecha probable de parto; el cuestionario no diagnostica ni descarta complicaciones.
- Revisar la traducción y pronunciación con hablantes de Abancay. La interfaz cuenta con un catálogo en runasimi basado en el quechua Collao, variante que la [Base de Datos Oficial de Pueblos Indígenas u Originarios](https://bdpi.cultura.gob.pe/pueblos/quechuas) sitúa en Abancay. Referencia para la terminología de salud: [Palabras clave para la atención en salud](https://cdn.www.gob.pe/uploads/document/file/322853/Palabras_clave_para_la_atenci%C3%B3n_en_salud__Quechua20190621-17253-16kczu5.pdf?v=1561140170).
- Las frases del catálogo tienen audio sintético sin conexión generado con [Meta MMS-TTS para quechua de Apurímac oriental](https://huggingface.co/facebook/mms-tts-qve), de Vineel Pratap y colaboradores. El modelo se ofrece bajo [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) y se usa para esta prueba no comercial. Los datos libres, como nombres, se leen con la voz instalada en el dispositivo.
- Verificar teléfonos y establecimientos locales. Los datos de ejemplo del diseño no se usan como datos reales.
- Autenticación, recuperación de datos, sincronización con MySQL, permisos, auditoría, copias de seguridad y evaluación de seguridad y privacidad.
- La app puede abrir el calendario del teléfono con una cita, pero la usuaria debe guardarla y configurar su aviso allí. Quedan pendientes pruebas de recordatorios, accesibilidad, dispositivos reales y validación visual completa frente a Figma.
- Sustituir el identificador y la firma de Android de prueba antes de distribuir una versión de producción.
