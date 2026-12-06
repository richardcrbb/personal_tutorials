document.querySelectorAll('.commands').forEach(el => {
    el.addEventListener('mousemove', e => {
        const rect = el.getBoundingClientRect();

        el.style.setProperty('--mouse-x', `${e.clientX - rect.left + 15}px`);
        el.style.setProperty('--mouse-y', `${e.clientY - rect.top + 15}px`);
    });
});

/*This script work in hand with .css file in the .commands {     and   .commands:hover::after {   */ 