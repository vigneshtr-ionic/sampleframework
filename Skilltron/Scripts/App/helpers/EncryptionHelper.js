Utils.namespace("Skilltron.app");

Skilltron.app.EncryptionHelper = (function () {
    var _doAESEncryption = function (key, iv, plainText) {
        key = CryptoJS.enc.Latin1.parse(key);
        iv = CryptoJS.enc.Latin1.parse(iv);
        return CryptoJS.AES.encrypt(CryptoJS.enc.Utf8.parse(plainText), key,
            {
                keySize: 128 / 8,
                iv: iv,
                mode: CryptoJS.mode.CBC,
                padding: CryptoJS.pad.ZeroPadding
            }).toString();
    };

    var _doAESDecryption = function (key, iv, plainText) {
        key = CryptoJS.enc.Latin1.parse(key);
        iv = CryptoJS.enc.Latin1.parse(iv);
        if (plainText == null) {
            return null;
        }
        return CryptoJS.AES.decrypt(plainText, key,
            {
                keySize: 128 / 8,
                iv: iv,
                mode: CryptoJS.mode.CBC,
                padding: CryptoJS.pad.ZeroPadding
            }).toString(CryptoJS.enc.Utf8);
    };

    return {
        doAESEncryption: _doAESEncryption,
        doAESDecryption: _doAESDecryption
    };

})();