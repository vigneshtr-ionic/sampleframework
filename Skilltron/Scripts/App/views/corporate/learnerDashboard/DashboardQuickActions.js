import { Component, PropTypes } from "react";
import QuicActionView from "../LearnerLandingV2/QuickActionView";
import withUniqueId from "../../../components/hoc/uniqueIdForComponents/withUniqueId";
class DashboardQuickActions extends Component {
    constructor(props) {
        super(props);
    }

    renderQuickActions = () => {
        const {user, userContext, navigateToFullScreenOfWidget, getMyPendingEvaluations, makeActionCentreRequestCall, hasPendingActions} = this.props;
        const widgetsToDisplay = this.props.getWidgetsToDisplayBasedOnEntitlements();
        return <QuicActionView
            user={user}
            userContext={userContext}
            widgetsToDisplay={widgetsToDisplay}
            navigateToFullScreenOfWidget={navigateToFullScreenOfWidget}
            getMyPendingEvaluations={getMyPendingEvaluations}
            makeActionCentreRequestCall={makeActionCentreRequestCall}
            hasPendingActions={hasPendingActions}
            onMenuItemSelected={this.props.onMenuItemSelected}
        />
    }

    render() {
        return this.renderQuickActions();
    }
}

DashboardQuickActions.propTypes = {
    user: PropTypes.object.isRequired,
}


DashboardQuickActions.defaultProps = {

}


export default withUniqueId(DashboardQuickActions, "dashboard-quick-action-1743606603870");
