class AzureConfig {
  static const String clientId = '96935091-449c-40b4-9335-de3009324a48';
  static const String redirectUri = 'msauth://com.franklab.frankscan/callback';
  static const String authority = 'https://login.microsoftonline.com/common';
  
  static const List<String> scopes = [
    'https://graph.microsoft.com/Files.ReadWrite',
    'https://graph.microsoft.com/User.Read',
  ];
  
  static const String graphApiEndpoint = 'https://graph.microsoft.com/v1.0';
}