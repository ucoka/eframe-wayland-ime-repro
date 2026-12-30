//! One focused text field. Prints a line whenever eframe ran a pass with `logic` but without `ui`.
//! With `--workaround`, `logic` repeats the last output, and the input method stays on.
use eframe::egui;
use std::time::Instant;

struct Repro {
    text: String,
    workaround: bool,
    start: Instant,
    last_ui: Instant,
    logic_without_ui: Option<Instant>,
    last_output: egui::PlatformOutput,
}

impl eframe::App for Repro {
    fn logic(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        self.report();
        self.logic_without_ui = Some(Instant::now()); // cleared by `ui`, if it is called
        if self.workaround {
            ctx.output_mut(|o| {
                o.ime = self.last_output.ime;
                o.cursor_icon = self.last_output.cursor_icon;
            });
        }
    }

    fn ui(&mut self, ui: &mut egui::Ui, _frame: &mut eframe::Frame) {
        // `logic` has just run for this frame, so forget it. An earlier one was reported there.
        self.logic_without_ui = None;
        if self.workaround {
            ui.ctx().output_mut(|o| {
                o.ime = None;
                o.cursor_icon = egui::CursorIcon::Default;
            });
        }
        self.last_ui = Instant::now();
        ui.ctx().request_repaint(); // as an app with an animation or a spinner does
        egui::CentralPanel::default().show(ui, |ui| {
            ui.label("Compose some text with an input method, and wait:");
            let field = ui.text_edit_singleline(&mut self.text);
            if ui.memory(|m| m.focused().is_none()) {
                field.request_focus();
            }
        });
    }

    fn output_hook(&mut self, _ctx: &egui::Context, output: &mut egui::FullOutput) {
        let o = &output.platform_output;
        self.last_output.ime = o.ime.map(|ime| egui::output::IMEOutput { should_interrupt_composition: false, ..ime });
        self.last_output.cursor_icon = o.cursor_icon;
    }
}

impl Repro {
    fn report(&mut self) {
        if let Some(at) = self.logic_without_ui.take() {
            eprintln!(
                "[repro] {:.3} s: logic-only pass, {} ms after the last ui",
                (at - self.start).as_secs_f32(),
                (at - self.last_ui).as_millis()
            );
        }
    }
}

fn main() -> eframe::Result {
    let workaround = std::env::args().any(|a| a == "--workaround");
    let now = Instant::now();
    eframe::run_native(
        "eframe IME repro",
        eframe::NativeOptions::default(),
        Box::new(move |_| {
            Ok(Box::new(Repro {
                text: String::new(),
                workaround,
                start: now,
                last_ui: now,
                logic_without_ui: None,
                last_output: Default::default(),
            }))
        }),
    )
}
