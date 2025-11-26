Utils.namespace("Skilltron.app");

import { MODULE_TYPE } from "../model/enum/ModuleType";
import { FIELD_TYPE } from "../model/enum/FieldType";
import { BUZZ_FILTER_CLS } from "../model/enum/BuzzFilterEnum";

/**
 * Prerequisite for SP Module.
 * SP module can not have classroom and live modules as pre-requisite.
 * @returns Array - Prerequisite modules.
 */
export const getSelfPacedPreRequisiteModules = () => {
    return [
        {
            fieldName: FIELD_TYPE.MODULE_TYPE,
            options: [
                { value: MODULE_TYPE.SELF_PACED },
                { value: MODULE_TYPE.MOOC },
            ],
        },
    ];
};

Skilltron.app.FilterUtilHelper = (function () {
    /**
     * Check if selected filters holds value of team or skill section.
     * User can select either team filter or skill filter at a time.
     * @returns {String} Class name to dynamically append.
     */
    const _getCurrentFilterCls = function(selectedFilters) {
        let currentFilterCls = "";
        const SPECIFIC_ITEM = Skilltron.model.BuzzSharePreferenceTypes.SPECIFIC_TEAM;
        const SKILL_LEVEL_USER = Skilltron.model.BuzzSharePreferenceTypes.SKILLLEVELUSER;
        if (selectedFilters[SKILL_LEVEL_USER]) {
            currentFilterCls = BUZZ_FILTER_CLS.SKILL_LIST_CTR;
        } else if (selectedFilters[SPECIFIC_ITEM]) {
            currentFilterCls = BUZZ_FILTER_CLS.TEAMS_LIST_CTR;
        }
        return currentFilterCls;
    }
    return {
        getCurrentFilterCls: _getCurrentFilterCls,
    };
})();
