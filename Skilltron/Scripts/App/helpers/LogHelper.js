
const  logActionEvent = (appName,event,dbPointer,userId,additionalData) => {

        console.log("Logging started");

        if(appName && event && dbPointer && userId) {
            let param = Object.keys(additionalData).map((a) => {
                return `${a}=${encodeURIComponent(additionalData[a])}`;
            }).join('&');

            let url = `https://pixeltracker.disprz.com/pixel.gif?app-name=${appName}&event=${event}&db-pointer=${dbPointer}&user-id=${userId}&${param}`;

            // Create an <img> element
            var img = document.createElement("img");
            img.style.display = "none";

            // Set the source URL for the image
            img.src = url;

            // Add a load event listener to the image
            img.addEventListener("load", function () {
            // Image has loaded, so remove it from the DOM
            img.parentNode.removeChild(img);
            });

            // Append the image to the DOM to trigger the loading
            document.body.appendChild(img);
            console.log("Logging success");
        } else {
            console.log("Logging reverted, invalid data");
        }

}


export {
    logActionEvent
}