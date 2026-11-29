// A field's error message, drawn the way the server draws one when it refuses a form: a line of
// small error-colored text right under the field ("Título não pode ficar em branco"). Shared by
// every check made in the browser, so a message reads the same whether it came from the page or
// from the server — and never as the browser's own bubble, which doesn't look like Memora.
const MESSAGE_CLASSES = "mt-1.5 font-sans text-[13px] text-error"
const FIELD_CLASS = "border-error!"

// The id of the field's message: <field id>_error, the same id the server's message uses, so a
// message from the browser replaces one from the server instead of stacking under it.
function messageId(field) {
  return `${field.id || field.name}_error`
}

// Shows message under the field (or under after, when the message belongs below a group of
// fields), marks the field as invalid for assistive technology and outlines it in the error color.
export function showFieldError(field, message, after = field) {
  const id = messageId(field)
  let element = document.getElementById(id)

  if (!element) {
    element = document.createElement("p")
    element.id = id
    element.className = MESSAGE_CLASSES
    after.insertAdjacentElement("afterend", element)
  }

  element.setAttribute("role", "alert")
  element.textContent = message
  field.setAttribute("aria-invalid", "true")
  field.classList.add(FIELD_CLASS)

  const describedBy = new Set((field.getAttribute("aria-describedby") || "").split(" ").filter(Boolean))
  describedBy.add(id)
  field.setAttribute("aria-describedby", [ ...describedBy ].join(" "))
}

// Takes the message away once the person changes the field, whichever side had shown it.
export function clearFieldError(field) {
  const id = messageId(field)
  document.getElementById(id)?.remove()
  field.removeAttribute("aria-invalid")
  field.classList.remove(FIELD_CLASS)

  const describedBy = (field.getAttribute("aria-describedby") || "").split(" ").filter(token => token && token !== id)
  if (describedBy.length) field.setAttribute("aria-describedby", describedBy.join(" "))
  else field.removeAttribute("aria-describedby")
}
