/// Configuración del servicio externo en tiempo de compilación.
abstract final class ApiConfig {
  static const githubApiToken = String.fromEnvironment('GITHUB_API_TOKEN');
  static const airQualityBaseUrl = String.fromEnvironment(
    'AIR_QUALITY_BASE_URL',
    defaultValue: 'https://air-quality-api.open-meteo.com',
  );
  static const openMeteoBaseUrl = String.fromEnvironment(
    'OPEN_METEO_BASE_URL',
    defaultValue: 'https://api.open-meteo.com',
  );
  static const openMeteoApiKey = String.fromEnvironment('OPEN_METEO_API_KEY');
  static const cuscoLatitude = -13.5318;
  static const cuscoLongitude = -71.9675;
  static const cuscoName = 'Cusco';
}
