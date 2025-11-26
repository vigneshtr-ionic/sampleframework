/**
 * Check if data is a valid json.
 * @param {*} data 
 * @returns {Boolean} true/false
 */
const isJSON = (data) => {
    try {
        JSON.parse(data);
        return true;
    } catch (error) {
        return false;
    }
};

export { isJSON };