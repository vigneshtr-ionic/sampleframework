import OJT_TYPE from "../model/microExperience/OjtType";

class OjtHelper {
    static isOjtTakeAvailable = countData => {
        const {current, history} = countData;
        return current.take > 0 || history.take > 0;
    };

    static isOjtConductAvailable = countData => {
        const {current, history} = countData;
        return current.conduct > 0 || history.conduct > 0;
    };

    static getOjtTakeItem = ojtCountData => {
        if (this.isOjtTakeAvailable(ojtCountData)) {
            const {current} = ojtCountData;
            return {
                count: current.take,
                isOJT: true,
                ojtType: OJT_TYPE.TAKE,
                countData: ojtCountData
            };
        }
        return null;
    };

    static getOjtConductItem = ojtCountData => {
        if (this.isOjtConductAvailable(ojtCountData)) {
            const {current} = ojtCountData;
            return {
                count: current.conduct,
                isOJT: true,
                ojtType: OJT_TYPE.CONDUCT,
                countData: ojtCountData
            };
        }
        return null;
    };
}

export default OjtHelper;
