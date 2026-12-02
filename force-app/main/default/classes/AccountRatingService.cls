/**
 * Reglas de negocio de Account.Rating.
 * Si AnnualRevenue es mayor que Rating_Threshold__mdt('Hot').Min_Annual_Revenue__c,
 * Rating pasa a 'Hot'. Si es igual, menor o nulo, el Rating no se toca
 * (tampoco se revierte cuando la facturación baja).
 * Se llama en contexto before: modifica los registros en memoria, sin DML.
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountRatingService {
  public static final String RATING_HOT = 'Hot';
  @TestVisible
  private static final String THRESHOLD_HOT = 'Hot';

  public static void applyHotRating(List<Account> accounts) {
    if (accounts == null || accounts.isEmpty()) {
      return;
    }
    Decimal minRevenue = getHotMinRevenue();
    if (minRevenue == null) {
      return;
    }
    for (Account acc : accounts) {
      if (
        acc.AnnualRevenue != null &&
        acc.AnnualRevenue > minRevenue &&
        acc.Rating != RATING_HOT
      ) {
        acc.Rating = RATING_HOT;
      }
    }
  }

  public static void sendNotification(List<Account> accounts) {
    System.debug('enviar notificacion');
  }

  @TestVisible
  private static Decimal getHotMinRevenue() {
    Rating_Threshold__mdt threshold = Rating_Threshold__mdt.getInstance(
      THRESHOLD_HOT
    );
    return threshold == null ? null : threshold.Min_Annual_Revenue__c;
  }
}
