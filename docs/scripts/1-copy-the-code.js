function copyText(element) {
    navigator.clipboard.writeText(element.innerText).then(() => {
    });
}