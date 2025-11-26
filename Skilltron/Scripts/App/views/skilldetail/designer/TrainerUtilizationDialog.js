import React from 'react';
import DisprzDialogBox from '../../../components/disprz-components/DialogBox/DisprzDialogBox';
import UserBadge from '../../../components/UserBadge';

const TrainerUtilizationDialog = ({
    isVisible,
    selectedSession,
    trainerUtilization,
    onUtilizationChange,
    onSubmit,
    onClose
}) => {
    const renderPresenters = selectedSession?.presenters
        ?.sort((a, b) => a.type.localeCompare(b.type))
        ?.map((presenter) => (
        <div key={presenter.userId} className="tupb-row">
            <div className="tupb-instructor">
                <UserBadge
                    user={presenter}
                    tooltipPosition={Skilltron.model.PositionTypes.RIGHT}
                />
                {`${presenter.firstName} ${presenter.lastName}`}
            </div>
            <input
                type="number"
                className="tupb-input"
                value={trainerUtilization?.[presenter.userId] || 0}
                min={0}
                max={100}
                onChange={(e) => onUtilizationChange(e, presenter.userId)}
            />
        </div>
    ));

    return (
        <DisprzDialogBox
            uniqueId={1697720513621}
            isVisible={isVisible}
            canShowOkButton={true}
            canShowCloseButton={true}
            canShowHeaderCloseButton={true}
            onCloseButtonClick={onClose}
            onDismissDialogBox={onClose}
            onOkButtonClick={onSubmit}
            bodyCtrCls="trainer-utilization-popup"
            okButtonLabel={S.getLocaleText("common.saveButton")}
            closeButtonLabel={S.getLocaleText("common.closeButton")}
            title={S.getLocaleText("skillDetailedView.creation.allocateSessionUtilization")}
            children={
                <div className="trainer-utilization-popup-body">
                    <div className="tupb-header">
                        <span>{S.getLocaleText("skillDetailedView.sessionView.instructor")}</span>
                        <span>{S.getLocaleText("skillDetailedView.sessionView.utilization")}</span>
                    </div>
                    {renderPresenters}
                    <div className="tupb-total-row">
                        <span>{S.getLocaleText("skillDetailedView.sessionView.totalSessionUtilization")}</span>
                        <span>100 %</span>
                    </div>
                </div>
            }
        />
    );
};

export default TrainerUtilizationDialog;