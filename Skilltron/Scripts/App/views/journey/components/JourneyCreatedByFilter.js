import React, {PropTypes} from "react";
import {createsByFilterOptions} from "../../../helpers/JourneyHelper";

const JourneyCreatedByFilter = ({user, countSummary, createdBy, isLoading, onChangeFilter, journeyType}) => {

    const options = createsByFilterOptions(user, countSummary, journeyType);

    const disabled = options.length <= 1 || isLoading;

    return (
        <SelectControl
            className={"new-btn created-by-filter trainer-dropdown"}
            placeholder={S.getLocaleText("trainerView.sortOptions.createdByLabel")}
            value={createdBy}
            options={options}
            onChange={onChangeFilter}
            clearable={false}
            searchable={false}
            aria-expanded={false}
            disabled={disabled}
        />
    )
}

JourneyCreatedByFilter.propTypes = {
    user: PropTypes.object.isRequired,
    createdBy: PropTypes.string.isRequired,
    isLoading: PropTypes.bool.isRequired,
    onChangeFilter: PropTypes.func.isRequired,
    countSummary: PropTypes.shape({
        onlyMeCount: PropTypes.number.isRequired,
        othersCount: PropTypes.number.isRequired,
        totalCount: PropTypes.number.isRequired
    }).isRequired,
    journeyType: PropTypes.number
}

export {
    JourneyCreatedByFilter
}
