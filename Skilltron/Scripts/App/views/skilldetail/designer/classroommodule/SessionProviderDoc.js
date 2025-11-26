const { PHYSICAL = 0, ZOOM, DISPRZ_LIVE_V2 : GAMEINAR, MS_TEAMS, MS_TEAMS_D, GMEET } = Skilltron.model.MOOCPartners.Partners;

const PermissionState = {
    ALLOWED: 'allowed',
    DENIED: 'denied',
    AUTO: 'auto'
};

class SessionProviderDoc extends React.Component {
    constructor(props) {
        super(props);
        const { activeTab } = props;
        const meetingTabs = [{
            key: PHYSICAL,
            label: S.getLocaleText("skillDetailedView.sessionView.physicalSession"),
            partnerId: null
        }].concat(
            (props.liveProviders || []).map(lp => ({
                key: lp.partnerId,
                label: lp.partnerName,
                partnerId: lp.partnerId
            }))
        );
        this.meetingTabs = meetingTabs;
        this.state = { activeTab: activeTab ?? PHYSICAL };
        this.setActiveTab = this.setActiveTab.bind(this);
    }

    componentDidUpdate(prevProps) {
        if (prevProps.activeTab !== this.props.activeTab) {
            this.setState({ activeTab: this.props.activeTab ?? PHYSICAL });
        }
    }

    setActiveTab(tabKey) {
        this.setState({ activeTab: tabKey });
    }

    renderPermission(permission) {
        let infoText;
        switch (permission) {
            case PermissionState.ALLOWED:
                infoText = S.getLocaleText("skillDetailedView.sessionView.allowed");
                break;
            case PermissionState.DENIED:
                infoText = S.getLocaleText("skillDetailedView.sessionView.denied");
                break;
            case PermissionState.AUTO:
                infoText = S.getLocaleText("skillDetailedView.sessionView.auto");
                break;
        }
        return <td title={infoText}>
            {permission === PermissionState.ALLOWED &&
                <span className="icon-check">✔</span>}
            {permission === PermissionState.DENIED &&
                <span className="icon-cross">✖</span>}
            {permission === PermissionState.AUTO &&
                [<span key="icon" className="icon-cross">✖</span>,
                <p key="text">({infoText})</p>]}
        </td>
    }

    render() {
        const { activeTab } = this.state;
        const permissions = PERMISSIONS_DATA.get(activeTab) || [];
        return (
            <div className="classroom-drawer-body">
                <div className="classroom-drawer-tabs">
                    {this.meetingTabs.map(tab => (
                        <button
                            key={tab.key}
                            className={"tab-button" + (activeTab === tab.key ? ' active' : '')}
                            onClick={() => this.setActiveTab(tab.key)}
                        >
                            {tab.label}
                        </button>
                    ))}
                </div>
                <table className="classroom-permissions-table">
                    <thead>
                        <tr>
                            <th>{S.getLocaleText("common.permission")}</th>
                            <th>{S.getLocaleText("skillDetailedView.sessionView.organizer")}</th>
                            <th>{S.getLocaleText("skillDetailedView.sessionView.instructor")}</th>
                            <th>{S.getLocaleText("skillDetailedView.sessionView.coInstructor")}</th>
                        </tr>
                    </thead>
                    <tbody>
                        {permissions.map(row => (
                            <tr key={row.permission}>
                                <td>{S.getLocaleText(row.permission)}</td>
                                {this.renderPermission(row.organizer)}
                                {this.renderPermission(row.presenter)}
                                {this.renderPermission(row.coPresenter)}
                            </tr>
                        ))}
                    </tbody>
                </table>
            </div>
        );
    }
}

const PERMISSIONS_DATA = new Map([
    [PHYSICAL, [
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.ALLOWED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.ALLOWED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.ALLOWED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED }
    ]],
    [ZOOM, [ // Zoom
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.AUTO, presenter: PermissionState.AUTO, coPresenter: PermissionState.AUTO }
    ]],
    [GAMEINAR, [ // Gameinar
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.AUTO, presenter: PermissionState.AUTO, coPresenter: PermissionState.AUTO }
    ]],
    [MS_TEAMS, [ // MS Teams
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.AUTO, presenter: PermissionState.AUTO, coPresenter: PermissionState.AUTO }
    ]],
    [MS_TEAMS_D, [ // MS Teams D
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.ALLOWED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.ALLOWED, presenter: PermissionState.DENIED, coPresenter: PermissionState.DENIED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.ALLOWED, presenter: PermissionState.DENIED, coPresenter: PermissionState.DENIED }
    ]],
    [GMEET, [ // Google Meet
        { permission: 'skillDetailedView.sessionView.startSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.sessionView.endSession', organizer: PermissionState.DENIED, presenter: PermissionState.ALLOWED, coPresenter: PermissionState.ALLOWED },
        { permission: 'skillDetailedView.creation.syncAttendance', organizer: PermissionState.AUTO, presenter: PermissionState.AUTO, coPresenter: PermissionState.AUTO }
    ]]
]);

export default SessionProviderDoc;
