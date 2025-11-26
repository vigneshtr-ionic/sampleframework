import React from "react";
import {LoadingState} from "../../../model/enum/LoadingState";
import ListLoader from "./components/ListLoader";

const withLoader = (WrapperComponent) => {
    return (props) => {
        const {loadingState, includeFiltersInResponse = false, limit} = props;

        if (loadingState === LoadingState.FETCHING) {
            return <ListLoader includeFiltersInResponse={includeFiltersInResponse} limit={limit}/>
        }

        return <WrapperComponent {...props}/>
    }
}

export default withLoader;
