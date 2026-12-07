/**
 * Panel de cliente clave para la página de Account.
 * - Tier__c y AnnualRevenue: LDS (getRecord).
 * - Casos abiertos: LDS (getRelatedListRecords con IsClosed = false).
 * - Umbral: Apex cacheable, porque la UI API no lee Custom Metadata.
 * - Edición de AnnualRevenue: modal c-account-revenue-edit-modal (LDS); el botón
 *   solo aparece si el usuario puede actualizar el campo (getObjectInfo).
 * Generado por IA: requiere revisión humana.
 */
import { LightningElement, api, wire } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import {
  getRecord,
  getFieldValue,
  getFieldDisplayValue,
  notifyRecordUpdateAvailable
} from "lightning/uiRecordApi";
import { getObjectInfo } from "lightning/uiObjectInfoApi";
import { getRelatedListRecords } from "lightning/uiRelatedListApi";
import getKeyClientThreshold from "@salesforce/apex/AccountKeyClientController.getKeyClientThreshold";
import AccountRevenueEditModal from "c/accountRevenueEditModal";

import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import TIER_FIELD from "@salesforce/schema/Account.Tier__c";
import ANNUAL_REVENUE_FIELD from "@salesforce/schema/Account.AnnualRevenue";

import AKC_Title from "@salesforce/label/c.AKC_Title";
import AKC_Tier from "@salesforce/label/c.AKC_Tier";
import AKC_NoTier from "@salesforce/label/c.AKC_NoTier";
import AKC_KeyClient from "@salesforce/label/c.AKC_KeyClient";
import AKC_NotKeyClient from "@salesforce/label/c.AKC_NotKeyClient";
import AKC_Gap from "@salesforce/label/c.AKC_Gap";
import AKC_ThresholdReached from "@salesforce/label/c.AKC_ThresholdReached";
import AKC_ThresholdNotConfigured from "@salesforce/label/c.AKC_ThresholdNotConfigured";
import AKC_OpenCases from "@salesforce/label/c.AKC_OpenCases";
import AKC_NoOpenCases from "@salesforce/label/c.AKC_NoOpenCases";
import AKC_NoSubject from "@salesforce/label/c.AKC_NoSubject";
import AKC_ErrorTitle from "@salesforce/label/c.AKC_ErrorTitle";
import AKC_GenericError from "@salesforce/label/c.AKC_GenericError";
import AKC_AnnualRevenue from "@salesforce/label/c.AKC_AnnualRevenue";
import AKC_EditRevenue from "@salesforce/label/c.AKC_EditRevenue";
import AKC_RevenueUpdated from "@salesforce/label/c.AKC_RevenueUpdated";

const ACCOUNT_FIELDS = [TIER_FIELD, ANNUAL_REVENUE_FIELD];
const CASE_FIELDS = [
  "Case.Id",
  "Case.CaseNumber",
  "Case.Subject",
  "Case.Priority"
];
const OPEN_CASES_WHERE = "{ IsClosed: { eq: false } }";
const MAX_CASES = 5;

/** Mensaje legible a partir de un error de wire/LDS/Apex. */
export function reduceError(error) {
  if (!error) {
    return AKC_GenericError;
  }
  const body = error.body;
  if (Array.isArray(body) && body.length && body[0].message) {
    return body.map((e) => e.message).join(", ");
  }
  if (body && typeof body.message === "string" && body.message) {
    return body.message;
  }
  if (typeof error.message === "string" && error.message) {
    return error.message;
  }
  return AKC_GenericError;
}

export default class AccountKeyClientPanel extends NavigationMixin(
  LightningElement
) {
  @api recordId;

  label = {
    AKC_Title,
    AKC_Tier,
    AKC_KeyClient,
    AKC_NotKeyClient,
    AKC_Gap,
    AKC_ThresholdReached,
    AKC_ThresholdNotConfigured,
    AKC_OpenCases,
    AKC_NoOpenCases,
    AKC_AnnualRevenue,
    AKC_EditRevenue
  };

  account;
  threshold;
  thresholdLoaded = false;
  cases = [];
  hasMoreCases = false;
  casesLoaded = false;
  canEditRevenue = false;
  /** Mensajes ya notificados: evita repetir el mismo toast en cada refresco del wire. */
  notifiedErrors = new Set();

  @wire(getRecord, { recordId: "$recordId", fields: ACCOUNT_FIELDS })
  wiredAccount({ data, error }) {
    if (data) {
      this.account = data;
    } else if (error) {
      this.account = undefined;
      this.notifyError(error);
    }
  }

  @wire(getObjectInfo, { objectApiName: ACCOUNT_OBJECT })
  wiredObjectInfo({ data }) {
    const fieldInfo = data?.fields?.[ANNUAL_REVENUE_FIELD.fieldApiName];
    // Si falla getObjectInfo, el botón queda oculto: es solo un atajo de edición.
    this.canEditRevenue = fieldInfo?.updateable === true;
  }

  @wire(getKeyClientThreshold)
  wiredThreshold({ data, error }) {
    if (error) {
      this.threshold = undefined;
      this.thresholdLoaded = true;
      this.notifyError(error);
    } else if (data !== undefined) {
      this.threshold = data;
      this.thresholdLoaded = true;
    }
  }

  @wire(getRelatedListRecords, {
    parentRecordId: "$recordId",
    relatedListId: "Cases",
    fields: CASE_FIELDS,
    where: OPEN_CASES_WHERE,
    sortBy: ["-Case.CreatedDate"],
    pageSize: MAX_CASES
  })
  wiredCases({ data, error }) {
    if (data) {
      this.cases = (data.records || []).map((rec) => ({
        id: rec.id,
        caseNumber: rec.fields.CaseNumber?.value,
        subject: rec.fields.Subject?.value || AKC_NoSubject,
        priority:
          rec.fields.Priority?.displayValue ?? rec.fields.Priority?.value
      }));
      this.hasMoreCases = Boolean(data.nextPageToken);
      this.casesLoaded = true;
    } else if (error) {
      this.cases = [];
      this.hasMoreCases = false;
      this.casesLoaded = true;
      this.notifyError(error);
    }
  }

  get isLoading() {
    return !this.account || !this.thresholdLoaded;
  }

  get tier() {
    if (!this.account) {
      return AKC_NoTier;
    }
    return (
      getFieldDisplayValue(this.account, TIER_FIELD) ??
      getFieldValue(this.account, TIER_FIELD) ??
      AKC_NoTier
    );
  }

  get annualRevenue() {
    const value = this.account
      ? getFieldValue(this.account, ANNUAL_REVENUE_FIELD)
      : null;
    return typeof value === "number" ? value : 0;
  }

  /** Valor real para mostrar (null si la cuenta no tiene facturación). */
  get annualRevenueValue() {
    return this.account
      ? getFieldValue(this.account, ANNUAL_REVENUE_FIELD)
      : null;
  }

  get hasThreshold() {
    return typeof this.threshold === "number";
  }

  get isKeyClient() {
    return this.hasThreshold && this.annualRevenue >= this.threshold;
  }

  /** Lo que le falta para alcanzar el umbral; 0 si ya lo alcanzó. */
  get gap() {
    if (!this.hasThreshold) {
      return null;
    }
    return Math.max(this.threshold - this.annualRevenue, 0);
  }

  get statusLabel() {
    return this.isKeyClient ? AKC_KeyClient : AKC_NotKeyClient;
  }

  get statusIcon() {
    return this.isKeyClient ? "utility:favorite" : "utility:info";
  }

  get statusVariant() {
    return this.isKeyClient ? "success" : "";
  }

  get hasCases() {
    return this.cases.length > 0;
  }

  get openCasesTitle() {
    const count = `${this.cases.length}${this.hasMoreCases ? "+" : ""}`;
    return `${AKC_OpenCases} (${count})`;
  }

  handleCaseClick(event) {
    this[NavigationMixin.Navigate]({
      type: "standard__recordPage",
      attributes: {
        recordId: event.currentTarget.dataset.id,
        objectApiName: "Case",
        actionName: "view"
      }
    });
  }

  async handleEditRevenue() {
    try {
      const result = await AccountRevenueEditModal.open({
        size: "small",
        label: AKC_EditRevenue,
        recordId: this.recordId
      });
      if (!result?.saved) {
        return;
      }
      // record-edit-form ya actualiza la caché de LDS; esto asegura el refresco
      // del resto de componentes de la página que leen el mismo registro.
      await notifyRecordUpdateAvailable([{ recordId: this.recordId }]);
      this.dispatchEvent(
        new ShowToastEvent({ title: AKC_RevenueUpdated, variant: "success" })
      );
    } catch (error) {
      this.notifyError(error);
    }
  }

  notifyError(error) {
    const message = reduceError(error);
    if (this.notifiedErrors.has(message)) {
      return;
    }
    this.notifiedErrors.add(message);
    this.dispatchEvent(
      new ShowToastEvent({
        title: AKC_ErrorTitle,
        message,
        variant: "error"
      })
    );
  }
}
