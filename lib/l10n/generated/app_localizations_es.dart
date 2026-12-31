// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Dispositivos e impresoras';

  @override
  String get viewDevices => 'Ver dispositivos';

  @override
  String get about => 'Acerca de';

  @override
  String get sortLabel => 'Ordenar:';

  @override
  String get sortName => 'Nombre';

  @override
  String get sortStatus => 'Estado';

  @override
  String get sortConnection => 'Conexión';

  @override
  String get groupLabel => 'Agrupar:';

  @override
  String get groupType => 'Tipo';

  @override
  String get groupStatus => 'Estado';

  @override
  String get groupConnection => 'Conexión';

  @override
  String get groupDefault => 'Predeterminado';

  @override
  String get windowsDevices => 'Dispositivos';

  @override
  String get windowsPrinters => 'Impresoras y plotters';

  @override
  String get windowsUnknown => 'Dispositivos desconocidos';

  @override
  String get addDevice => 'Añadir dispositivo';

  @override
  String get addPrinter => 'Añadir impresora';

  @override
  String get refreshDevices => 'Actualizar dispositivos';

  @override
  String get close => 'Cerrar';

  @override
  String get tryAgain => 'Intentar de nuevo';

  @override
  String get unableToLoadDevices => 'No se pudieron cargar los dispositivos';

  @override
  String unableToQuerySystemDevices(Object error) {
    return 'No se pudieron consultar los dispositivos del sistema: $error';
  }

  @override
  String get noConnectedDevices =>
      'No se encontraron dispositivos ni impresoras conectados.';

  @override
  String knownDevices(int count) {
    return '$count dispositivos conocidos';
  }

  @override
  String addItemUnavailable(Object item) {
    return '$item estará disponible cuando se añada la integración con la configuración del sistema.';
  }

  @override
  String get aboutDescription =>
      'Una vista centralizada de Linux para descubrir y gestionar dispositivos e impresoras conectados.';

  @override
  String get aboutDevelopedBy => 'Desarrollado por SortOmega';

  @override
  String get aboutProjectRepository => 'Repositorio del proyecto';

  @override
  String get aboutViewRepository => 'Abrir repositorio';

  @override
  String get aboutLicense => 'Licencia';

  @override
  String get aboutLicenseGpl2 => 'Licencia Pública General GNU v2.0';

  @override
  String get aboutViewLicense => 'Ver licencia GPL-2.0';

  @override
  String get language => 'Idioma';

  @override
  String get settings => 'Configuración';

  @override
  String get appearance => 'Apariencia';

  @override
  String get theme => 'Temática';

  @override
  String get themeCupertino => 'Cupertino';

  @override
  String get themeMaterial => 'Material';

  @override
  String get themeFluent => 'Fluent';

  @override
  String get colorMode => 'Modo de color';

  @override
  String get light => 'Claro';

  @override
  String get dark => 'Oscuro';

  @override
  String get systemDefault => 'Predeterminado del sistema';

  @override
  String get interfaceSize => 'Tamaño de interfaz';

  @override
  String get interfaceSizeLarge => 'Grande';

  @override
  String get interfaceSizeNormal => 'Normal';

  @override
  String get interfaceSizeCompact => 'Compacto';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get english => 'Inglés';

  @override
  String get spanish => 'Español';

  @override
  String get printers => 'Impresoras';

  @override
  String get plotters => 'Plotters';

  @override
  String get monitors => 'Monitores';

  @override
  String get televisions => 'Televisores';

  @override
  String get smartTvs => 'Smart TVs';

  @override
  String get headsets => 'Auriculares';

  @override
  String get microphones => 'Micrófonos';

  @override
  String get mice => 'Ratones';

  @override
  String get keyboards => 'Teclados';

  @override
  String get phones => 'Teléfonos';

  @override
  String get cameras => 'Cámaras';

  @override
  String get storage => 'Almacenamiento';

  @override
  String get speakers => 'Altavoces';

  @override
  String get gameConsoles => 'Consolas';

  @override
  String get unknownDevices => 'Dispositivos desconocidos';

  @override
  String get bluetoothDevices => 'Dispositivos Bluetooth';

  @override
  String get usb => 'USB';

  @override
  String get bluetooth => 'Bluetooth';

  @override
  String get audioJack => 'Conector de audio';

  @override
  String get hdmi => 'HDMI';

  @override
  String get displayPort => 'DisplayPort';

  @override
  String get integrated => 'Integrado';

  @override
  String get network => 'Red';

  @override
  String get local => 'Local';

  @override
  String get unknownConnection => 'Conexión desconocida';

  @override
  String get active => 'Activo';

  @override
  String get inactive => 'Inactivo';

  @override
  String get disconnected => 'Desconectado';

  @override
  String get deviceInfoTab => 'Info';

  @override
  String get deviceConfigTab => 'Confg';

  @override
  String get workInProgress => 'En desarrollo';

  @override
  String get deviceId => 'ID del dispositivo';

  @override
  String get deviceType => 'Tipo de dispositivo';

  @override
  String get deviceStatus => 'Estado';

  @override
  String get deviceConnection => 'Conexión';

  @override
  String get devicePort => 'Puerto';

  @override
  String get deviceDetails => 'Detalles';

  @override
  String get usbPortPath => 'Puerto USB interno';

  @override
  String get usbVendorId => 'ID del proveedor USB';

  @override
  String get usbProductId => 'ID del producto USB';

  @override
  String get usbManufacturer => 'Fabricante USB';

  @override
  String get usbProduct => 'Producto USB';

  @override
  String get usbSerialNumber => 'Número de serie USB';

  @override
  String get usbDeviceClass => 'Clase de dispositivo USB';

  @override
  String get usbDeviceSubClass => 'Subclase de dispositivo USB';

  @override
  String get usbDeviceProtocol => 'Protocolo de dispositivo USB';

  @override
  String get usbSpeed => 'Velocidad USB';

  @override
  String get usbVersion => 'Versión USB';

  @override
  String get usbHardwareId => 'ID de hardware USB';

  @override
  String get bluetoothAddress => 'Dirección Bluetooth';

  @override
  String get bluetoothIcon => 'Icono Bluetooth';

  @override
  String get bluetoothClass => 'Clase Bluetooth';

  @override
  String get bluetoothName => 'Nombre Bluetooth';

  @override
  String get bluetoothAlias => 'Alias de Bluetooth';

  @override
  String get bluetoothModalias => 'Modalias de Bluetooth';

  @override
  String get bluetoothAppearance => 'Apariencia de Bluetooth';

  @override
  String get bluetoothSerialNumber => 'Número de serie Bluetooth';

  @override
  String get bluetoothVendorId => 'ID del proveedor Bluetooth';

  @override
  String get bluetoothProductId => 'ID del producto Bluetooth';

  @override
  String get bluetoothManufacturerData => 'Datos del fabricante Bluetooth';

  @override
  String get bluetoothServiceData => 'Datos del servicio Bluetooth';

  @override
  String get bluetoothUuids => 'UUID de servicios Bluetooth';

  @override
  String get deviceVendor => 'Proveedor';

  @override
  String get deviceComponents => 'Componentes';

  @override
  String get routers => 'Routers y puntos de acceso';

  @override
  String get networkDevices => 'Dispositivos de red';

  @override
  String get displayConnector => 'Conector de pantalla';

  @override
  String get displayManufacturer => 'Fabricante EDID';

  @override
  String get displayModel => 'Modelo de pantalla';

  @override
  String get displayResolution => 'Resolución actual';

  @override
  String get displayRefreshRate => 'Frecuencia de actualización';

  @override
  String get displaySupportedResolutions => 'Resoluciones compatibles';

  @override
  String get displayPhysicalSize => 'Tamaño físico';

  @override
  String get displayProductCode => 'Código de producto EDID';

  @override
  String get displaySerialNumber => 'Número de serie EDID';

  @override
  String get audioSampleSpecification => 'Formato de audio';

  @override
  String get audioChannelMap => 'Canales de audio';

  @override
  String get audioSinkState => 'Estado de salida de audio';

  @override
  String get networkScanInProgress => 'Buscando dispositivos en la red…';

  @override
  String networkScanFailed(Object error) {
    return 'Falló la búsqueda de red: $error';
  }

  @override
  String get refreshNetworkDevices => 'Buscar dispositivos de red';

  @override
  String get cancelNetworkScan => 'Cancelar búsqueda de red';

  @override
  String get networkSettings => 'Detección de red';

  @override
  String get automaticNetworkSearch => 'Buscar automáticamente';

  @override
  String get automaticNetworkSearchDescription =>
      'Buscar dispositivos de red al iniciar y cada minuto.';
}
