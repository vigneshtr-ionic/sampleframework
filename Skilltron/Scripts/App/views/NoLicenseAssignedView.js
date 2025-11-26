import React from "react-library/react";
const NoLiceneAssignedView = (props) => {
    return (
        <div className={`forbidden-link-overall-container`}>
        <div className="forbidden-link-container">
            <SkilltronUI.util.SlickImage
                imageUrl={"Images/NoLicenseAssigned.svg"}
            />
            <span className="forbidden-link-heading">
                {Skilltron.app.AppHelper.getLocaleText(
                    "common.noLicenseAssigned.heading"
                )}
            </span>
            <span className="forbidden-link-subHeading">
                {Skilltron.app.AppHelper.getLocaleText(
                    "common.noLicenseAssigned.subHeading"
                )}
            </span>
            <AppButton
                clickHandler={() =>
                    Skilltron.app.AppHelper.navigateToUrl("/", false)
                }
                buttonCls="discover-btn"
                buttonLabel={S.getLocaleText(
                    "common.noLicenseAssigned.okay"
                )}
            />
        </div>
    </div>
    );
};

export default NoLiceneAssignedView;