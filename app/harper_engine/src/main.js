import { binaryInlined } from 'harper.js/binaryInlined';
import { Dialect, WorkerLinter } from 'harper.js';

const status = document.getElementById('status');
let linter;

function send(payload) {
  const message = JSON.stringify(payload);
  if (window.HarperBridge?.postMessage) window.HarperBridge.postMessage(message);
}

async function initialize() {
  try {
    linter = new WorkerLinter({ binary: binaryInlined, dialect: Dialect.American });
    await linter.setup();
    status.textContent = 'Harper is ready';
    send({ type: 'ready' });
  } catch (error) {
    status.textContent = `Harper failed to load: ${error?.message ?? error}`;
    send({ type: 'error', message: String(error) });
  }
}

window.checkText = async (text) => {
  if (!linter) {
    send({ type: 'error', message: 'Grammar engine is not ready yet.' });
    return;
  }
  try {
    const lints = await linter.lint(String(text ?? ''));
    const issues = lints.map((lint) => {
      const span = lint.span();
      const suggestions = [];
      for (const suggestion of lint.suggestions()) {
        const replacement = suggestion.get_replacement_text();
        if (replacement !== undefined && replacement !== null) suggestions.push(String(replacement));
      }
      return {
        message: lint.message(),
        start: span.start,
        end: span.end,
        suggestions,
      };
    });
    send({ type: 'results', issues });
  } catch (error) {
    send({ type: 'error', message: String(error) });
  }
};

initialize();
