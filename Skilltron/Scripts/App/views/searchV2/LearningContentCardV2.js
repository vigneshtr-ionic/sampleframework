import { TrainerSearchTabsV2 } from "../../model/enum/TrainerSearchTabsV2";

Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.searchV2");

SkilltronUI.view.searchV2.LearningContentCardV2 = React.createClass({
    propTypes: {
        module: React.PropTypes.object,
        key: React.PropTypes.number,
        removeModule: React.PropTypes.bool
    },

    getDefaultProps: function () {
        return {
            module: null,
            key: 0,
            removeModule: false
        };
    },

    view: function () {
        const {
            moduleId,
            name,
            description,
            estimatedTime,
            moduleImageUrl,
            moduleType,
            moduleTypeImageUrl,
            enrolledUsers,
            removedOn,
        } = this.props.module;
        return (
            <div className="content-card-wrapper" key={moduleId}>
                <search-wrapper
                    allTerminologies={JSON.stringify(
                        Skilltron.app.TerminologyHelper.getAllTerminology()
                    )}
                >
                    <learning-content-card
                        key={moduleId}
                        id={moduleId}
                        title={name}
                        description={description}
                        duration={
                            estimatedTime / 60 < 1 || estimatedTime > 60
                                ? estimatedTime * 60
                                : estimatedTime
                        }
                        imageUrl={moduleImageUrl}
                        type={moduleType}
                        providerImageUrl={moduleTypeImageUrl}
                        enrollments={enrolledUsers}
                        removedOn={removedOn}
                        isContentCollection={true}
                        removeModule={this.props.removeModule || null}
                        moduleCardCtrCls={`select-module-container`}
                    />
                </search-wrapper>
            </div>
        );
    },

    render: function () {
        return this.view();
    },
});
