//this is custom used to compare the user profile information for UserManipulationScreen.js
export function checkIfTwoVariablesAreEqual(value1, value2) {

    if ((value1 === null || value1 === '') && (value2 === null || value2 === '')) {
        return true;
    }

    if (typeof value1 !== typeof value2) {
        if ((typeof value1 === 'string' && !isNaN(Number(value1))) ||
            (typeof value2 === 'string' && !isNaN(Number(value2)))) {
            return Number(value1) === Number(value2);
        }
        return false;
    }

    if (typeof value1 !== 'object' || value1 === null || value2 === null) {
        return value1 === value2;
    }

    if (Array.isArray(value1) !== Array.isArray(value2)) return false;

    if (Array.isArray(value1)) {
        if (value1.length !== value2.length) return false;
        for (let i = 0; i < value1.length; i++) {
            if (!checkIfTwoVariablesAreEqual(value1[i], value2[i])) return false;
        }
        return true;
    }

    const keys1 = Object.keys(value1);
    const keys2 = Object.keys(value2);
    if (keys1.length !== keys2.length) return false;

    for (let key of keys1) {
        if (key === 'managers' || key === 'reportees') {
            const userIdsManagerTypesObj1 = Array.isArray(value1[key]) ? value1[key].map(item => ({ userId: item.userId, managerType: item.managerType })).sort((a, b) => a.userId - b.userId) : [value1[key].userId];
            const userIdsManagertypeObj2 = Array.isArray(value2[key]) ? value2[key].map(item => ({ userId: item.userId, managerType: item.managerType })).sort((a, b) => a.userId - b.userId) : [value2[key].userId];
            if (!checkIfTwoVariablesAreEqual(userIdsManagerTypesObj1, userIdsManagertypeObj2)) return false;
        }
        else if (key === 'reportees') {
            const userIds1 = Array.isArray(value1[key]) ? value1[key].map(item => item.userId).sort() : [value1[key].userId];
            const userIds2 = Array.isArray(value2[key]) ? value2[key].map(item => item.userId).sort() : [value2[key].userId];
            if (!checkIfTwoVariablesAreEqual(userIds1, userIds2)) return false;
        } else {
            if (!checkIfTwoVariablesAreEqual(value1[key], value2[key])) return false;
        }
    }

    return true;
};

export function normalizeAdminRestrictionsData(obj) {
    const { udfValues, ...rest } = obj;

    const normalizedUdfValues = udfValues?.map(({ userId, ...item }) => item);

    return {
        ...rest,
        udfValues: normalizedUdfValues
    };
};

export function normalizeContextPermissionsList(data) {
    return data?.map(context => ({
        ...context,
        permissions: context.permissions.map(permission => ({
            ...permission,
            checked: permission.checked !== undefined ? permission.checked : false
        }))
    }));
};