const compareModularMonolithUrls = (sourceUrl, targetUrl) => {
    /*
     Source Url is config Url Ex: "api/quiz/{0}/getDetails";
     Target Url is actual Url Ex: "api/quiz/121/getDetails"; where 121 ia quiz id
     If the url pattern matchs then it will return true else false. 
    */
    const sourceUrlSplit = sourceUrl.split('/');
    const targetUrlSplit = targetUrl.split('/');

    if (sourceUrlSplit.length !== targetUrlSplit.length) {
        return false;
    }
    let matched = true;
    sourceUrlSplit.forEach((item, index) => {
        matched &= sourceUrlSplit[index].startsWith('{') || sourceUrlSplit[index].toLocaleUpperCase() === targetUrlSplit[index].toLocaleUpperCase()
    })

    return matched;
}

 isApiMovedtoModularMonolith = (modularApis, urlPath) => {
    if (modularApis && modularApis.length) {
        const path = urlPath.split('?')[0];
        const isMovedToModularMonolith = modularApis.find((configUrl) => compareModularMonolithUrls(configUrl, path))
        return !!isMovedToModularMonolith;
    }
    return false;
}

module.exports = isApiMovedtoModularMonolith;
