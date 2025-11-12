import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.applyTheme(this.storedTheme || "dark")
  }

  toggle(event) {
    event.preventDefault()
    const nextTheme = this.currentTheme === "dark" ? "light" : "dark"
    this.applyTheme(nextTheme)
  }

  applyTheme(theme) {
    document.body.classList.remove("theme-dark", "theme-light")
    document.body.classList.add(`theme-${theme}`)
    localStorage.setItem("preferredTheme", theme)
    this.element.textContent = theme === "dark" ? "🌙 Светлая тема" : "☀️ Тёмная тема"
  }

  get storedTheme() {
    return localStorage.getItem("preferredTheme")
  }

  get currentTheme() {
    return document.body.classList.contains("theme-light") ? "light" : "dark"
  }
}
