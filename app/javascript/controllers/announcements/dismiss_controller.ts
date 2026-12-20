import {Controller} from "@hotwired/stimulus";

const STORAGE_KEY = "dismissedAnnouncements";

export default class DismissController extends Controller {
    static values = { id: String }

    declare readonly idValue: string;

    connect() {
        if (this.readDismissed().includes(this.idValue)) {
            this.element.classList.add("d-none");
        }
    }

    dismiss() {
        const dismissed = this.readDismissed();
        if (!dismissed.includes(this.idValue)) {
            dismissed.push(this.idValue);
            this.writeDismissed(dismissed);
        }

        this.element.classList.add("d-none");
    }

    private readDismissed(): string[] {
        try {
            const parsed = JSON.parse(window.localStorage.getItem(STORAGE_KEY) ?? "[]");
            return Array.isArray(parsed) ? parsed : [];
        } catch {
            return [];
        }
    }

    private writeDismissed(ids: string[]) {
        try {
            window.localStorage.setItem(STORAGE_KEY, JSON.stringify(ids));
        } catch {
            // Storage can be blocked. The banner then returns on the next page load.
        }
    }
}
