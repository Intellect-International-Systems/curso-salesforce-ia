/**
 * Tests del modal de edición de facturación anual.
 * Generado por IA: requiere revisión humana.
 */
import { createElement } from "lwc";
import AccountRevenueEditModal from "c/accountRevenueEditModal";
import { mockClose } from "lightning/modal";

// lightning/modal se resuelve al mock de jest-mocks/ (ver jest.config.js).

const RECORD_ID = "001000000000001AAA";

function createComponent() {
  const element = createElement("c-account-revenue-edit-modal", {
    is: AccountRevenueEditModal
  });
  element.recordId = RECORD_ID;
  document.body.appendChild(element);
  return element;
}

const q = (element, selector) => element.shadowRoot.querySelector(selector);
const byId = (element, id) => q(element, `[data-id="${id}"]`);

async function flush() {
  await Promise.resolve();
  await Promise.resolve();
}

describe("c-account-revenue-edit-modal", () => {
  afterEach(() => {
    while (document.body.firstChild) {
      document.body.removeChild(document.body.firstChild);
    }
    jest.clearAllMocks();
  });

  it("abre el formulario de la cuenta con solo el campo AnnualRevenue", () => {
    const element = createComponent();
    const form = q(element, "lightning-record-edit-form");
    expect(form.recordId).toBe(RECORD_ID);
    expect(form.objectApiName).toBe("Account");
    const fields = element.shadowRoot.querySelectorAll("lightning-input-field");
    expect(fields).toHaveLength(1);
    expect(fields[0].fieldName.fieldApiName).toBe("AnnualRevenue");
    expect(q(element, "lightning-spinner")).toBeNull();
  });

  it("muestra los textos de encabezado y botones aunque open() reciba label", () => {
    // LightningModal.open({ label }) asigna label antes de montar el componente.
    const element = createElement("c-account-revenue-edit-modal", {
      is: AccountRevenueEditModal
    });
    element.label = "Título desde open()";
    element.recordId = RECORD_ID;
    document.body.appendChild(element);

    expect(q(element, "lightning-modal-header").label).toBe(
      "c.AKC_EditRevenue"
    );
    expect(byId(element, "save").label).toBe("c.AKC_Save");
    expect(byId(element, "cancel").label).toBe("c.AKC_Cancel");
  });

  it("al guardar bloquea los botones y muestra el spinner", async () => {
    const element = createComponent();
    byId(element, "save").click();
    await flush();

    expect(q(element, "lightning-spinner")).not.toBeNull();
    expect(byId(element, "save").disabled).toBe(true);
    expect(byId(element, "cancel").disabled).toBe(true);
    expect(mockClose).not.toHaveBeenCalled();
  });

  it("guardado exitoso cierra el modal informando que se guardó", async () => {
    const element = createComponent();
    byId(element, "save").click();
    q(element, "lightning-record-edit-form").dispatchEvent(
      new CustomEvent("success", { detail: { id: RECORD_ID } })
    );
    await flush();

    expect(mockClose).toHaveBeenCalledTimes(1);
    expect(mockClose).toHaveBeenCalledWith({ saved: true });
  });

  it("error al guardar mantiene el modal abierto y permite reintentar", async () => {
    const element = createComponent();
    byId(element, "save").click();
    q(element, "lightning-record-edit-form").dispatchEvent(
      new CustomEvent("error", { detail: { message: "Sin acceso" } })
    );
    await flush();

    expect(mockClose).not.toHaveBeenCalled();
    expect(q(element, "lightning-spinner")).toBeNull();
    expect(byId(element, "save").disabled).toBe(false);
    expect(q(element, "lightning-messages")).not.toBeNull();
  });

  it("cancelar cierra sin guardar", async () => {
    const element = createComponent();
    byId(element, "cancel").click();
    await flush();

    expect(mockClose).toHaveBeenCalledWith({ saved: false });
  });
});
