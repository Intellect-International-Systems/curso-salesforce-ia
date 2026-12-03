/**
 * Modal para editar AnnualRevenue de una cuenta.
 * Guarda con LDS (lightning-record-edit-form): respeta FLS y actualiza la caché de LDS.
 * Devuelve { saved: true } al cerrar tras guardar; { saved: false } si se cancela.
 * Generado por IA: requiere revisión humana.
 */
import { api } from "lwc";
import LightningModal from "lightning/modal";

import ACCOUNT_OBJECT from "@salesforce/schema/Account";
import ANNUAL_REVENUE_FIELD from "@salesforce/schema/Account.AnnualRevenue";

import AKC_EditRevenue from "@salesforce/label/c.AKC_EditRevenue";
import AKC_Save from "@salesforce/label/c.AKC_Save";
import AKC_Cancel from "@salesforce/label/c.AKC_Cancel";

export default class AccountRevenueEditModal extends LightningModal {
  @api recordId;

  // No usar "label": LightningModal ya la expone como @api (título del modal)
  // y open({ label }) la sobrescribiría, dejando los textos vacíos.
  labels = { AKC_EditRevenue, AKC_Save, AKC_Cancel };
  objectApiName = ACCOUNT_OBJECT.objectApiName;
  revenueField = ANNUAL_REVENUE_FIELD;
  isSaving = false;

  handleSave() {
    this.setSaving(true);
    this.refs.form.submit();
  }

  handleSuccess() {
    this.setSaving(false);
    this.close({ saved: true });
  }

  /** lightning-messages ya muestra el detalle del error dentro del modal. */
  handleError() {
    this.setSaving(false);
  }

  handleCancel() {
    this.close({ saved: false });
  }

  setSaving(value) {
    this.isSaving = value;
    // Evita cerrar el modal (Esc / X) a mitad del guardado.
    this.disableClose = value;
  }
}
