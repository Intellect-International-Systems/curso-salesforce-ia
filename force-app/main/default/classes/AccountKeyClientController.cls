/**
 * Controller de solo lectura para el LWC accountKeyClientPanel.
 * Devuelve el umbral de facturación anual para ser "cliente clave", tomado de
 * Rating_Threshold__mdt (registro Hot). La UI API no lee Custom Metadata,
 * por eso este dato no puede venir de LDS.
 * Generado por IA: requiere revisión humana.
 */
public with sharing class AccountKeyClientController {
  /** DeveloperName del registro de Rating_Threshold__mdt que define al cliente clave. */
  @TestVisible
  private static String thresholdName = 'Hot';

  /**
   * Umbral mínimo de AnnualRevenue para ser cliente clave,
   * o null si el registro no existe o no tiene valor.
   */
  @AuraEnabled(cacheable=true)
  public static Decimal getKeyClientThreshold() {
    Rating_Threshold__mdt threshold = Rating_Threshold__mdt.getInstance(
      thresholdName
    );
    return threshold == null ? null : threshold.Min_Annual_Revenue__c;
  }
}
