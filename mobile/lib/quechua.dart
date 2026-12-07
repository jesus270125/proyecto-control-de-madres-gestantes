String quechua(String text) {
  final exact = quechuaCatalog[text];
  if (exact != null) return exact;
  final step = RegExp(r'^Paso (\d+) de (\d+)$').firstMatch(text);
  if (step != null) return '${step[1]} / ${step[2]} ñiqin';
  final month = RegExp(r'^(\w+) (\d{4})$').firstMatch(text);
  if (month != null && quechuaCatalog.containsKey(month[1])) {
    return '${quechuaCatalog[month[1]]} ${month[2]}';
  }
  for (final entry in _prefixes.entries) {
    if (text.startsWith(entry.key)) {
      final suffix = text.substring(entry.key.length);
      return '${entry.value}${suffix.split(', ').map((word) => quechuaCatalog[word] ?? word).join(', ')}';
    }
  }
  return text;
}

final quechuaCatalog = <String, String>{
  for (final row in _catalog.trim().split('\n'))
    row.substring(0, row.indexOf('|')).replaceAll(r'\n', '\n'): row
        .substring(row.indexOf('|') + 1)
        .replaceAll(r'\n', '\n'),
};

const _prefixes = {
  'Hola, ': 'Rimaykullayki, ',
  'Semana estimada ': 'Yupasqa semana ',
  'Semanas estimadas: ': 'Yupasqa semanakuna: ',
  'Fecha probable de parto: ': 'Wachakuy kanman kay p’unchawpi: ',
  'Parto probable estimado ': 'Wachakuy kanman kay p’unchawpi: ',
  'Última regla: ': 'Qhipa killa yawarnin: ',
  'Fecha: ': 'P’unchaw: ',
  'Próximo control:\n': 'Qatiq qhawachikuy:\n',
  'Vacunas: ': 'Wakunakuna: ',
  'Tu menú: ': 'Mikhunayki: ',
  'Elige ': 'Akllay ',
};

String? quechuaAudioKey(String phrase) {
  final normalized = phrase.trim();
  if (!_recorded.contains(normalized)) return null;
  var hash = 5381;
  for (final unit in normalized.codeUnits) {
    hash = (hash * 33 + unit) % 4294967296;
  }
  return hash.toRadixString(16);
}

final _recorded = {
  ...quechuaCatalog.values.map((text) => text.trim()),
  ..._prefixes.values.map((text) => text.trim()),
  ..._numbers.values,
  ..._unitsAfterTens.values,
  'p’unchaw',
  'kilu',
  'punto',
  'hinaspa',
  'ñiqin',
};

Iterable<String> quechuaSpeechParts(String phrase) sync* {
  final text = phrase.trim();
  if (text.isEmpty) return;
  if (_recorded.contains(text)) {
    yield text;
    return;
  }
  for (final translated in _prefixes.values) {
    final prefix = translated.trim();
    if (text.startsWith(prefix) && text.length > prefix.length) {
      yield prefix;
      yield* quechuaSpeechParts(text.substring(prefix.length));
      return;
    }
  }
  final parts = text.split(
    RegExp(r'(?<=[,.!?])\s+|\n|\s*[·/:]\s*|(?<=\d)\s+(?=\D)|(?<=\D)\s+(?=\d)'),
  );
  if (parts.length > 1) {
    for (final part in parts) {
      yield* quechuaSpeechParts(part.replaceFirst(RegExp(r',$'), ''));
    }
    return;
  }
  final number = int.tryParse(text);
  if (number != null && number >= 0 && number < 10000) {
    yield* _readNumber(number);
    return;
  }
  if (RegExp(r'^\+?\d{5,}$').hasMatch(text)) {
    for (final digit in text.replaceFirst('+', '').split('')) {
      yield _numbers[int.parse(digit)]!;
    }
    return;
  }
  final decimal = RegExp(r'^(\d{1,4})[.,](\d{1,3})$').firstMatch(text);
  if (decimal != null) {
    yield* _readNumber(int.parse(decimal[1]!));
    yield 'punto';
    for (final digit in decimal[2]!.split('')) {
      yield _numbers[int.parse(digit)]!;
    }
    return;
  }
  yield quechua(text);
}

Iterable<String> _readNumber(int number) sync* {
  final known = _numbers[number];
  if (known != null) {
    yield known;
    return;
  }
  final scale = number >= 1000
      ? 1000
      : number >= 100
      ? 100
      : 10;
  final count = number ~/ scale;
  final remainder = number % scale;
  if (count > 1) yield* _readNumber(count);
  yield _numbers[scale]!;
  if (scale == 10 && remainder != 0) {
    yield _unitsAfterTens[remainder]!;
  } else if (remainder != 0) {
    yield* _readNumber(remainder);
  }
}

const _unitsAfterTens = {
  1: 'hukniyuq',
  2: 'iskayniyuq',
  3: 'kimsayuq',
  4: 'tawayuq',
  5: 'pichqayuq',
  6: 'suqtayuq',
  7: 'qanchisniyuq',
  8: 'pusaqniyuq',
  9: 'isqunniyuq',
};

const _numbers = {
  0: 'ch’usaq',
  1: 'huk',
  2: 'iskay',
  3: 'kimsa',
  4: 'tawa',
  5: 'pichqa',
  6: 'suqta',
  7: 'qanchis',
  8: 'pusaq',
  9: 'isqun',
  10: 'chunka',
  11: 'chunka hukniyuq',
  12: 'chunka iskayniyuq',
  13: 'chunka kimsayuq',
  14: 'chunka tawayuq',
  15: 'chunka pichqayuq',
  16: 'chunka suqtayuq',
  17: 'chunka qanchisniyuq',
  18: 'chunka pusaqniyuq',
  19: 'chunka isqunniyuq',
  100: 'pachak',
  1000: 'waranqa',
};

const _catalog = r'''
Pausar lectura|Uyariyta suyaykachiy
Continuar lectura|Uyariyta qatichiy
Repetir lectura|Kutichispa uyariy
Fecha de control pasada|Qhawachikuypa p’unchawninña pasarun
Control realizado|Qhawachikuyniyki rurasqaña
Programado|P’unchaw akllasqa
No se pudo cargar la cita.|Qhawachikuyta rikuchiyta manam atikurqanchu.
Cita guardada en Wawayki.|Qhawachikuy p’unchaw Wawaykipi waqaychasqaña.
Elegir fecha|P’unchawta akllay
Reprogramar cita|Qhawachikuy p’unchawta tikray
Elige una fecha más cercana.|Aswan qaylla p’unchawta akllay.
Para recibir un recordatorio, guarda el evento y activa el aviso en tu calendario.|Yuyarichisunaykipaq, qhawachikuy p’unchawta waqaychay, telefonoykipa p’unchaw yupayninpi yuyarichinata hap’ichiy.
Acude al establecimiento de salud más cercano.|Aswan qaylla hampina wasiman riy.
Hospital Regional Guillermo Díaz de la Vega|Guillermo Díaz de la Vega hatun hampina wasi
Av. Daniel Alcides Carrión s/n, Abancay|Daniel Alcides Carrión hatun ñanpi, Abancay llaqtapi
Llamar a la central|Hampina wasipa centralninta waqyay
Central|Central
Ver fuente oficial|Ofisial willakuyta qhaway
No se pudo abrir la fuente.|Ofisial willakuyta kichayta manam atikurqanchu.
Ver dónde acudir|Mayman rinaykita qhaway
Pendiente|Manaraq hunt’achisqachu
Completado|Hunt’achisqaña
Completa tu plan con tu obstetra y la persona que te acompaña.|Wachakuyniyki wakichisqata wachachiqniykiwan, kuska riqniykiwan hunt’achiy.
Transporte alternativo|Huk awtu rinaykipaq
Si falla mi primera opción|Ñawpaq akllasqay mana kaptin
Tus datos y tu privacidad|Kikinpa waqaychasqa willakuyniykikuna
Tus datos se guardan cifrados en este teléfono. Si descargas o compartes el carné, el PDF puede quedar fuera de Wawayki.|Willakuyniykikuna kay telefonopi hark’aspa waqaychasqa. Qhawachikuy qillqata tiraspa utaq rakispa, PDF Wawaykimanta hawaqpi qhipanman.
Revisar antes de compartir|Manaraq rakichkaspa qhawariy
El PDF incluye las fechas y las mediciones que ves aquí.|PDF qillqapi kay p’unchawkuna, tupusqa yupaykunapas kachkan.
Incluir todos los controles|Llapan qhawachikuykunata yapay
Si está desactivado, se incluyen los tres más recientes.|Mana hap’ichisqa kaptin, qhipa kimsa qhawachikuykunallam kanqa.
Periodo|Pacha
Compartir PDF|PDF qillqata rakiy
Preparación para el parto|Wachakuyta wakichiy
Lactancia|Wawata ñuñuchiy
Cuidados después del parto|Wachakuspa qhipaman qhawarikuy
Prepara tu plan con tu obstetra. Guarda cómo llegar, quién te acompaña y qué documentos llevar.|Wachachiqniykiwan wachakuyniykita wakichiy. Imayna rinaykita, pi kuska risqanta, ima qillqakuna apanaykita waqaychay.
Pide apoyo para iniciar la lactancia y para revisar el agarre de tu bebé. El MINSA recomienda leche materna exclusiva los primeros seis meses.|Wawaykita ñuñuchiyta qallarinaykipaq, allin hap’isqanta qhawarinaykipaq yanapachikuy. MINSA nisqanman hina ñawpaq suqta killa mamapa ñuñunllata quy.
Antes del alta, acuerda tu próximo control. Conoce las señales de alarma después del parto y dónde pedir ayuda.|Hampina wasimanta manaraq lluqsichkaspa, qatiq qhawachikuyniykita rimariy. Wachakuspa qhipaman manchay rikch’aykunata, maypi yanapachikunata riqsiy.
Fuente: Ministerio de Salud del Perú.|Maymanta: Piruw suyupa Ministerio de Salud nisqan.
Bienvenida|Allin hamusqayki
Elige tu idioma|Simiykita akllay
Runasimi (quechua)|Runasimi
Quechua|Runasimi
Español|Kastilla simi
Guía rápida|Utqaylla yanapakuynin
1\nRegístrate|Huk\nSutiykita qillqay
2\nTus controles|Iskay\nQhawachikuyniykikuna
3\nPide ayuda|Kimsa\nYanapachikuy
Empezar →|Qallariy →
Mis datos|Kikinmanta willakuyniy
¿Quién hace el registro?|Pitaq qillqachkan?
Yo|Ñuqa
Un familiar|Aylluymanta huk runa
Agente comunitario|Llaqtapa yanapaqnin
Nombre|Suti
Edad|Wata
Comunidad|Llaqta
Fecha de la última regla (opcional)|Qhipa killa yawar qallarisqan p’unchaw
Es una estimación basada en la última regla. Confírmala con tu profesional de salud.|Qhipa killa yawarniykimanta yupasqallam. Wachachiqwan chiqaqchay.
Revisa la fecha con tu profesional de salud|Wachachiqwan p’unchawta qhawariy
Ingresa tu nombre|Sutiykita qillqay
Revisa la edad|Wataykita qhawariy
Ingresa tu comunidad|Llaqtaykita qillqay
No se pudieron guardar los datos.|Willakuykunata waqaychayta manam atikurqanchu.
Guardar|Waqaychay
Tu embarazo|Wiksayuq kayniyki
Completa o confirma tus fechas con tu obstetra.|Wachachiqwan p’unchawkunata chiqaqchay.
Próximo control prenatal:|Qatiq wiksayuq qhawachikuy:
Agrega tu próxima cita|Qatiq qhawachikuyniykita qillqay
¿Cómo estás hoy?|Imaynallam kachkanki kunan?
Bien|Allin
Regular|Aslla allin
Mal|Mana allin
Ver señales y pedir orientación|Manchay rikch’aykunata qhaway, yanapachikuy
Mis controles|Qhawachikuyniykuna
Educación|Yachakuy
Señales de alerta|Manchay rikch’aykuna
Señales de alarma|Manchay rikch’aykuna
Pedir ayuda|Yanapachikuy
Editar mis datos|Willakuyniyta allichay
Mi plan de parto|Wachakuyniy wakichiy
Mi plan de parto →|Wachakuyniy wakichiy →
Plan de parto y emergencia|Wachakuyta wakichiy
Inicio|Qallariy
Controles|Qhawachikuy
Alertas|Manchaykuna
Ajustes|Allichay
Configuración|Allichay
Idioma|Simi
Tamaño de letra|Qillqapa sayaynin
Reducir letra|Qillqata uchuychay
Aumentar letra|Qillqata hatunyachiy
Volumen|Uyarinapa kallpan
Modo sin conexión|Internet mana kasqampi
Tus datos se guardan en este dispositivo.|Willakuyniykikuna kay telefonollapim waqaychasqa.
Ayuda|Yanapakuy
Cómo usar la app|Imayna kay appta llamk’achiy
Registra tus datos, agrega tus controles y configura tu red de apoyo.|Willakuyniykita qillqay, qhawachikuyniykikunata yapay, yanapaqniykikunata akllay.
Si tienes alguna duda|Ima tapukuyniyki kaptin
Acude a tu establecimiento o llama al 113 para orientación en salud.|Hampina wasiman riy utaq 113 yupayta waqyay, yanapachikunaykipaq.
Contactos importantes|Waqyanayki runakuna
Guarda el número de tu establecimiento y de tu agente comunitario.|Hampina wasipa, llaqta yanapaqniykipa telefonon yupayta waqaychay.
Red de apoyo|Yanapaqniykikuna
Mi establecimiento de salud|Hampina wasiyni
Mi agente comunitario|Llaqtaypa yanapaqnin
Emergencia de mi localidad|Llaqtaypa utqay yanapakuynin
Verifica los números con tu establecimiento de salud. Llamar necesita cobertura telefónica.|Hampina wasipi yupaykunata chiqaqchay. Waqyanaykipaq telefonoykipa señalnin kanan.
Llamar a la línea 113 de orientación en salud|Hampiy willakuyta uyarinaykipaq 113 yupayta waqyay
Llamar al 113 para orientación en salud|Hampiy willakuyta uyarinaykipaq 113 yupayta waqyay
Agrega un número de confianza|Iñinayki runapa telefonon yupayta qillqay
Agregar número|Yupayta yapay
Llamar|Waqyay
Teléfono del agente|Yanapaqpa telefonon
Teléfono del establecimiento|Hampina wasipa telefonon
Número de emergencia local|Utqay yanapakuypa yupaynin
Número de teléfono|Telefonopa yupaynin
Editar número|Yupayta allichay
Agrega primero un número de teléfono.|Ñawpaqta telefonopa yupayninta qillqay.
No se pudo abrir el teléfono.|Telefonota kichayta manam atikurqanchu.
No se pudo abrir el mapa.|Mapata kichayta manam atikurqanchu.
Agrega el establecimiento que deseas buscar.|Maskhanayki hampina wasipa sutinta qillqay.
Buscar en mapa (requiere internet)|Mapapi maskhay (internetwan)
Dónde atenderme|Maypim wachakusaq
Cómo trasladarme|Imaynatam risaq
Cómo llegar|Imaynatam chayasaq
Dirección|Maypi kasqan
Mapa ilustrativo|Maypi kasqan rikch’achiy
Casa de espera materna|Wiksayuq mamakuna suyanan wasi
Pregunta en el establecimiento si hay un lugar cercano donde esperar el parto.|Hampina wasipi tapukuy, wachakuyta suyanaykipaq qaylla wasi kanchu.
Transporte principal|Ñawpaq akllasqa awtu
Ambulancia o movilidad del establecimiento|Ambulansya utaq hampina wasipa awtun
Vehículo de la comunidad|Llaqtapa awtun
Mototaxi o combi|Mututaksi utaq kumbi
Familiar o vecino|Ayllu utaq wasi masiyki
Datos del traslado|Rinapaq willakuykuna
Transporte|Rinapaq awtu
Nombre del conductor|Awtu purichiqpa sutin
Acompañante principal|Ñawpaq kuska riq
Segundo acompañante|Iskay ñiqin kuska riq
Quién cuida mi casa o mis hijos|Pitaq wasiymi utaq wawaykunata qhawanqa
No se pudo abrir el plan.|Wakichisqata kichayta manam atikurqanchu.
No se pudo guardar el plan.|Wakichisqata waqaychayta manam atikurqanchu.
Quién me acompaña|Pitaq kuska riwanqa
Toca para completar|Ñit’iy hunt’achinaykipaq
Qué llevar|Imata apana
Carné prenatal|Wiksayuq qhawachikuy qillqa
Ropa del bebé|Wawapa p’achan
Ropa para la madre|Mamapa p’achan
Guardar mi plan|Wakichisqayta waqaychay
Plan guardado en este dispositivo.|Wakichisqayki kay telefonopi waqaychasqaña.
Contactos para una emergencia|Utqay yanapakuypaq waqyanakuna
Emergencia|Utqay yanapakuy
Elige y conversa con tu establecimiento de salud sobre dónde atender tu parto.|Maypi wachakunaykimanta hampina wasipi rimariy.
Prepara con anticipación cómo llegar al establecimiento, también de noche o en una emergencia.|Ñawpaqta wakichiy imayna hampina wasiman rinaykita, tutapipas utqayllapas.
Elige una persona de confianza y conversa con ella sobre tus preferencias.|Iñinayki runata akllay. Imata munasqaykimanta paywan rimay.
Establecimiento de salud|Hampina wasi
Transporte y contacto|Rinapaq awtu, waqyana
Nombre y contacto|Suti, waqyana
Opciones de traslado|Rinapaq akllanakuna
Ambulancia|K’irikunata apaq awtu
Taxi|Taksi
Vehículo familiar|Ayllupa awtun
Otro|Huk
Mis preferencias de parto|Imaynam wachakuyta munani
Conversa sobre estas preferencias con tu equipo de salud.|Imata munasqaykimanta hampina wasipi rimariy.
Parto vertical|Sayaspa wachakuy
Que me acompañe un familiar|Aylluymanta huk runa qatiwachun
Que me atiendan en quechua|Runasimipi rimapawaychik
Llevar mi abrigo o ropa tradicional|Q’uñi p’achayta utaq llaqtaypa p’achanta apasaq
Próximo control:\nToca para agregar una fecha|Qatiq qhawachikuy:\nP’unchawta akllanaykipaq ñit’iy
Agregar al calendario del teléfono|Telefonopa p’unchaw yupananman yapay
Historial de controles|Ñawpaq qhawachikuykuna
Aún no has registrado controles.|Manaraq qhawachikuykunata qillqarqankichu.
Aún no tienes controles registrados.|Manaraq qhawachikuyniykikuna qillqasqachu.
Registrar control|Qhawachikuyta qillqay
Carné prenatal digital|Wiksayuq qhawachikuy qillqa telefonopi
La fecha de la cita se guarda en este teléfono. Confírmala con tu establecimiento.|Qhawachikuypa p’unchawnin kay telefonopi waqaychasqa. Hampina wasipi chiqaqchay.
No se pudieron cargar los controles.|Qhawachikuykunata rikuchiyta manam atikurqanchu.
No se pudo abrir el calendario de este teléfono.|Telefonopa p’unchaw yupayninta kichayta manam atikurqanchu.
No se pudo guardar el control.|Qhawachikuyta waqaychayta manam atikurqanchu.
No se pudo abrir el almacenamiento. Los datos no se han borrado.|Waqaychana kichayta manam atikurqanchu. Willakuykunam kachkan.
Fecha|P’unchaw
Peso (kg)|Llasaynin (kg)
Peso\n(kg)|Llasaynin\n(kg)
Peso kg|Llasaynin
Presión arterial (mmHg)|Yawarpa tanqaynin (mmHg)
Presión\n(mmHg)|Yawar tanqaynin\n(mmHg)
Presión mmHg|Yawar tanqaynin
Sistólica|Hanaq tanqay
Diastólica|Uray tanqay
Hemoglobina (g/dL)|Hemoglobina (g/dL)
Hemoglobina\n(g/dL)|Hemoglobina\n(g/dL)
Hemoglobina g/dL|Hemoglobina
Vacunas (opcional)|Wakunakuna (munaspa)
Copia los valores de tu control. La aplicación no interpreta los resultados.|Qhawachikuyniykipa yupayninkunata qillqay.
Ingresa un número mayor que cero|Ch’usaqmanta aswan hatun yupayta qillqay
Ingresa un número entero mayor que cero|Ch’usaqmanta aswan hatun hunt’asqa yupayta qillqay
Tus controles registrados|Qillqasqa qhawachikuyniykikuna
Descargar|Tiray
Compartir|Rakiy
Mi carné prenatal|Wiksayuq qhawachikuy qillqay
Registro personal. Consultar y validar con el personal de salud.|Kikinpa qillqan. Hampiqwan chiqaqchay.
Carné guardado.|Qhawachikuy qillqa waqaychasqaña.
No se pudo compartir el archivo.|Qillqata rakiyta manam atikurqanchu.
No se pudo guardar el archivo.|Qillqata waqaychayta manam atikurqanchu.
Toca una fecha futura para programar tu próximo control.|Qatiq qhawachikuyniykita wakichinaykipaq p’unchawta ñit’iy.
Mes anterior|Ñawpaq killa
Mes siguiente|Qatiq killa
Enero|Iniru killa
Febrero|Pibriru killa
Marzo|Marsu killa
Abril|Awril killa
Mayo|Mayu killa
Junio|Hunyu killa
Julio|Hulyu killa
Agosto|Agustu killa
Septiembre|Sitiymbri killa
Octubre|Uktubri killa
Noviembre|Nuwiymbri killa
Diciembre|Disiymbri killa
Cuestionario de síntomas|Unquymanta tapukuykuna
¿Tienes sangrado vaginal?|Warmi kayniykimanta yawar hamuchkanchu?
¿Tienes dolor de cabeza intenso o persistente?|Umayki sinchitachu nanachkan utaq mana sayaylla?
¿Tienes hinchazón repentina de cara o manos?|Uyayki utaq makiykikuna qunqaylla punkirunchu?
¿Tienes visión borrosa?|Ñawiyki manachu sut’ita rikuchkan?
¿Tienes fiebre?|Kuerpuyki rupachkanchu?
¿Has notado que tu bebé se mueve menos de lo habitual?|Wawayki ñawpaqmantapas pisillatachu kuyuchkan?
Sí|Arí
No|Mana
← Atrás|← Kutiy
Siguiente →|Qatiq →
Ver resultado|Qhawachisqata rikuy
Si tienes una emergencia, busca atención sin esperar a terminar el cuestionario.|Manchay kaptin, mana tapukuykunata tukuspa utqaylla hampina wasiman riy.
Estado de encuesta|Tapukuykunapa kutichiynin
Pregunta|Tapukuy
N°|Ñiqin
Respuesta|Kutichiy
Señal de alarma: busca atención ahora.|Manchay rikch’ay. Kunanlla hampina wasiman riy.
No se reportaron señales en estas preguntas. La encuesta no descarta complicaciones.|Kay tapukuykunapi manchay rikch’ayta manam willankichu. Chaywanpas unquy kanman.
Qué hacer|Imata rurana
Descripción|Willakuy
Consulta si tienes dudas|Tapukuyniyki kaptin tapukuy
Ten tu carné a la mano.|Qhawachikuy qillqaykita makiykipi apay.
Emergencia: llamar|Utqay yanapakuypaq waqyay
Llamar al establecimiento|Hampina wasita waqyay
Llamar al agente comunitario|Llaqtapa yanapaqninta waqyay
Volver a Inicio|Qallariyman kutiy
Orientación general, no es un diagnóstico médico.|Yanapakuypaq willakuymi. Hampiqmi unquyta riqsin.
Busca atención inmediatamente|Utqaylla hampina wasiman riy
Cuida tu salud y consulta si tienes dudas|Qhali kayniykita waqaychay, tapukuyniyki kaptin tapukuy
Acude ahora al establecimiento de salud. Pide a una persona de confianza que te acompañe y ayuda para trasladarte.|Kunanlla hampina wasiman riy. Iñinayki runata mañakuy kuska rinaykipaq, rinaykipipas yanapasunaykipaq.
Si te sientes mal o tienes alguna preocupación, comunícate con tu establecimiento de salud. No ignores síntomas nuevos.|Mana allin kachkaspayki utaq llakisqa kaspayki, hampina wasiman willay. Musuq unquy rikch’ariptin tapukuy.
Contactos de apoyo|Yanapaqniykipa waqyanankuna
Ver mi plan de parto|Wachakuyniy wakichisqata qhaway
Si aparece una señal de peligro, busca atención inmediata sin esperar a repetir la encuesta.|Manchay rikch’ay kaptin utqaylla hampina wasiman riy, ama kutimanta tapukuykunata suyaychu.
Sangrado vaginal|Warmi kaynin yawarchay
Dolor de cabeza intenso o persistente|Sinchi utaq mana sayaq uma nanay
Visión borrosa|Mana sut’i rikuy
Hinchazón repentina de cara o manos|Qunqaylla uya utaq maki punkiy
Fiebre|Kuerpu rupay
Pérdida de líquido por la vagina|Warmi kayninmanta unu lluqsimuy
Convulsiones o desmayo|Kuerpu khatatay utaq yuyay chinkay
Disminución de los movimientos del bebé|Wawapa pisilla kuyuriynin
Si presentas alguna señal de peligro, acude inmediatamente al establecimiento de salud acompañada.|Manchay rikch’ay kaptin, utqaylla hampina wasiman riy huk runawan kuska.
Contactar a mi establecimiento|Hampina wasiyta waqyay
Responder encuesta|Tapukuykunata kutichiy
Hacer cuestionario de síntomas|Unquymanta tapukuykunata kutichiy
Fuente: MINSA, Rotafolio para el cuidado de la gestante.|Maymanta: MINSA, wiksayuq mamata qhawarinapaq qillqa.
Alimentación|Mikhuy
Producto en quechua|Mikhuypa sutin runasimipi
Alimentos constructores|Kuerputa wiñachiq mikhuykuna
Ayudan a formar y mantener los tejidos del cuerpo.|Kuerpupa wiñayninta kallpachanku.
Alimentos reguladores|Qhali kayta qhawaq mikhuykuna
Incluye frutas y verduras variadas en tus comidas.|Imaymana ruru, yuyu mikhuykunata mikhuy.
Alimentos energéticos|Kallpa quq mikhuykuna
Complementan tus comidas y aportan energía.|Mikhunaykita hunt’achinku, kallpata qunku.
Arma tu menú|Mikhunaykita wakichiy
Arma tu menú →|Mikhunaykita wakichiy →
Constructores|Wiñachiqkuna
Reguladores|Qhali kayta qhawaqkuna
Energéticos|Kallpa quqkuna
Elige un alimento de cada grupo para armar tu plato.|Sapa huñumanta huk mikhuyta akllay.
Elige un alimento|Huk mikhuyta akllay
Elegir|Akllay
Cambiar|Tikray
Sangrecita|Yawar kanka
Carne|Aycha
Huevo|Runtu
Habas|Hawas
Lentejas|Lintihas
Frejoles|Purutu
Zanahoria|Sanahurya
Espinaca|Ispinaka
Tomate|Tumati
Naranja|Larankha
Papaya|Papaya
Zapallo|Sapallu
Papa|Papa
Maíz|Sara
Camote|Kumara
Quinua|Kinuwa
Kiwicha|Kiwicha
Cañihua|Qañiwa
Ver preparación|Wakichinata qhaway
Ver preparación →|Wakichinata qhaway →
Esta actividad es educativa y no sustituye una indicación nutricional personalizada.|Kayqa yachakunapaqmi. Mikhunaykimanta hampiqniykiwan rimay.
Fuente: contenidos de alimentación para gestantes del MINSA. Consulta recomendaciones personales con tu profesional de salud.|Maymanta: MINSA, wiksayuq mamakunapa mikhunanmanta. Hampiqniykiwan rimay.
Preparación|Wakichiy
Ingredientes|Mikhuy wakichinapaq
Una forma sencilla de preparar tus alimentos|Mikhuyniykita sasa mana kaspa wakichiy
3 de 3 completos|Kimsa huñuta hunt’achirqanki
Cocina bien la carne, sangrecita o huevo que elegiste hasta que esté completamente cocido.|Akllasqayki aychata, yawar kankata utaq runtuta allinta yanuy, chayasqaña kanan kama.
Lava la menestra y hiérvela hasta que esté tierna. Si necesita remojo, hazlo antes de cocinar.|Purutu hina mikhuyta mayllay, chaymanta yanuy llamp’u kanan kama. Unupi kanan kaptin ñawpaqta churay.
Lava y pela la fruta. Sírvela por separado.|Ruruta mayllay, qaranta qhuruy. Sapallanpi qaray.
Lava y cocina la verdura hasta que esté tierna.|Yuyuta mayllay, chaymanta yanuy llamp’u kanan kama.
Lava y cocina el alimento energético hasta que esté bien cocido.|Kallpa quq mikhuyta mayllay, allintataq yanuy chayasqaña kanan kama.
Escuchar preparación|Wakichiyta uyariy
Lávate las manos y lava los alimentos con agua segura.|Makiyniykita mayllay, mikhuykunatapas ch’uya unuwan mayllay.
Lava bien la quinua y hiérvela hasta que esté cocida.|Kinuwata allinta mayllay, chaymanta yanuy chayasqaña kanan kama.
Sirve los alimentos preparados y consume agua segura.|Wakichisqa mikhuyta qaray, ch’uya unuta upyay.
Ajusta las porciones y recomendaciones con tu profesional de salud.|Hayk’a mikhunaykimanta hampiqniykiwan rimay.
Hierro y vacunas|Yawar kallpachaq, wakunakuna
Hierro|Yawar kallpachaq
Vacunas|Wakunakuna
¿Para qué sirve?|Imapaqtaq allin?
Cómo tomarlo|Imaynatam upyana
Alimentos con hierro|Yawar kallpachaqniyuq mikhuykuna
Recordatorio diario|Sapa p’unchaw yuyarichiy
Recordatorio de hierro|Yawar kallpachaqmanta yuyarichiy
Guárdalo y confirma la repetición en tu calendario.|P’unchaw yupaykipi waqaychay, sapa p’unchaw yuyarichisunaykita chiqaqchay.
La dosis y las fechas las indica tu obstetra|Hayk’ata, ima p’unchaw upyanaykita wachachiqmi willasunki
Registrar en mis controles|Qhawachikuyniykunapi qillqay
Ver alimentos con hierro|Yawar kallpachaqniyuq mikhuykunata qhaway
Vacuna contra el tétanos y la difteria (dT)|Tétanos difteria unquykunamanta hark’aq wakuna dT
Vacuna contra la tos ferina (dTpa)|Tos ferina unquymanta hark’aq wakuna dTpa
Vacuna contra la influenza|Influenza unquymanta hark’aq wakuna
Consulta si te corresponde la vacuna contra el tétanos y la difteria.|Tétanos difteria unquykunamanta wakunata churanayki kanchu, tapukuy.
Pregunta por la vacuna que ayuda a proteger a tu bebé de la tos ferina.|Wawaykita tos ferina unquymanta hark’aq wakunamanta tapukuy.
Consulta cómo protegerte de la gripe y sus complicaciones.|Gripimanta imayna hark’akunamanta tapukuy.
El hierro ayuda a prevenir la anemia|Yawar kallpachaqmi yawar pisiyayta hark’an
Protege tu salud y la de tu bebé|Qhali kayniykita, wawaykipa qhali kaynintapas qhaway
Consulta en tu establecimiento qué vacunas corresponden durante tu embarazo y lleva tu carné a tus controles.|Hampina wasipi tapukuy ima wakunata churanaykipaq. Qhawachikuyman qillqaykita apay.
Consulta qué vacunas corresponden durante tu embarazo.|Ima wakunata churanaykimanta tapukuy.
Toma el suplemento indicado por tu profesional de salud. Si tienes molestias, consulta antes de cambiarlo.|Hampiqpa nisqan yawar kallpachaqta upyay. Mana allin kaptin manaraq tikrachkaspa tapukuy.
Toma el suplemento de hierro indicado por tu profesional de salud.|Hampiqpa nisqan yawar kallpachaqta upyay.
Registra las vacunas que te indiquen en Mis controles.|Churasqa wakunakunata qhawachikuyniykipi qillqay.
Incluye alimentos con hierro, como sangrecita, carnes y menestras, según las indicaciones de tu profesional.|Hampiqpa nisqanman hina, yawar kallpachaqniyuq mikhuykunata mikhuy. Yawar kankata, aychata, purututa.
Ir a mis controles|Qhawachikuyniykunaman riy
Información general. Consulta tu esquema y tratamiento en el establecimiento de salud.|Yanapakuypaq willakuymi. Hampina wasipi hampiyta, wakunakunatapas tapukuy.
Cuidados|Qhawarikuy
Descanso|Samay
Descansa y conversa con tu profesional de salud sobre las actividades adecuadas para ti.|Samay. Imata ruranaykimanta hampiqniykiwan rimay.
Abrígate|Q’uñichikuy
Mantente abrigada y cómoda según el clima de tu comunidad.|Llaqtaykipa pacha kasqanman hina q’uñichikuy.
Higiene y agua|Ch’uyanchakuy, unu
Lávate las manos con agua y jabón y bebe agua segura.|Makiyniykita unuwan hawunwan mayllay, ch’uya unuta upyay.
Actividad física suave|Allimanta puriy
Si tu profesional de salud lo permite, camina y realiza actividad física suave.|Hampiqniyki arí niptin, puriy, allimanta kuyuriy.
Evita riesgos|Manchaymantam karunchakuy
Evita el alcohol, el tabaco y tomar medicamentos sin indicación profesional.|Ama machana upyaychu, ama sigarruta pitaychu. Hampiq mana niptin ama hampita upyaychu.
Controles prenatales|Wiksayuq qhawachikuykuna
Acude a tus controles y lleva tus resultados y tu carné prenatal.|Qhawachikuyniykikunaman riy, qillqaykikunata apay.
Procura una alimentación variada y sigue las indicaciones de tu establecimiento de salud.|Imaymana mikhuykunata mikhuy, hampina wasipa nisqanta ruray.
Información general. Sigue las indicaciones de tu profesional de salud.|Yanapakuypaq willakuymi. Hampiqpa nisqanta ruray.
Escuchar|Uyariy
Leer pantalla|Kay qhawana qillqata uyariy
Escuchar ayuda|Yanapakuyta uyariy
Detener lectura|Uyariyta sayachiy
Volver|Kutiy
Cancelar|Saqiy
Continuar|Qatiy
Elige la fecha|P’unchawta akllay
Elige la hora|Urasta akllay
Día|P’unchaw
Mes|Killa
Año|Wata
Hora (0–23)|Uras
Minuto|Minutu
Revisa los números ingresados.|Qillqasqayki yupaykunata qhawariy.
No se pudo reproducir el audio.|Uyarichiyta manam atikurqanchu.
RIMAYKULLAYKI|Rimaykullayki
''';
