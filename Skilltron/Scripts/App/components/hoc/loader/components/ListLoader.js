import React from "react";

const ListLoader = (props) => {
    const {includeFiltersInResponse = false, limit} = props;

    const horizontalPadding = () => {
        const horizontalPadding = 32;
        return {padding: `0px ${horizontalPadding}px`};
    }

    return <div
        className={"program-result-container full-height {0}".format(includeFiltersInResponse ? "col-xs-9 include-filter-container" : "")}
        style={horizontalPadding()}>
        <ul className={"corp-program-list"}>
            {[...Array(limit)].map((item, index) => {
                return <div className={"new-corp-prog-item-container new-trainer-listing corp-trainer-listing"}
                            key={index}>
                    <div className={'img-container show-loading-animation placeholder'}/>
                </div>
            })}
        </ul>
    </div>
}

export default ListLoader;
