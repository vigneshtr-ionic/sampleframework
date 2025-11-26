//return first and last name starting letter
const getInitials = (userFullName) => {
    if (userFullName) {
        let nameParts = userFullName.trim().split(" ");
        return nameParts.map(function (part, index) {
            return part.length >= 1 && (index === 0 || index === nameParts.length - 1) ? part[0] : "";
        }).join('');
    }
};

const trimText = (text) => {
    return text?.trim();
}

const isNilOrEmpty = (value) =>{
    return _.isNil(value) || _.isEmpty(_.trim(value));
}

const isNumber = (number) => {
    const regex = /^(0|[1-9]\d*)$/;
    return regex.test(number);
};

export {getInitials, trimText, isNilOrEmpty, isNumber}