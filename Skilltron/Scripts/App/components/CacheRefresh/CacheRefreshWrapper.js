import React, { PropTypes } from 'react';

class CacheRefreshWrapper extends React.Component {
  constructor(props) {
    super(props);
    this.state = {
      cooldown: 0,
    };
    this.timer = null;
    this.COOL_DOWN_THRESHOLD = 60;
  }

  componentDidUpdate(_, prevState) {
    if (this.state.cooldown > 0 && prevState.cooldown === 0) {
      this.startCooldownTimer();
    }
  }

  componentWillUnmount() {
    if (this.timer) {
      clearInterval(this.timer);
    }
  }

  startCooldownTimer = () => {
    this.timer = setInterval(() => {
      this.setState((prevState) => {
        if (prevState.cooldown <= 1) {
          clearInterval(this.timer);
          return { cooldown: 0 };
        }
        return { cooldown: prevState.cooldown - 1 };
      });
    }, 1000);
  };

  handleRefreshClick = () => {
    const { componentId } = this.props;
    
    if (this.state.cooldown === 0) {
      Skilltron.app.AppHelper.fire("corporateflow:onCacheRefreshClick", componentId);

      this.setState({ cooldown: this.COOL_DOWN_THRESHOLD }); 
    }
  };

  getHumanizedText = (seconds) => {
    const duration = moment.duration(seconds, 's');
    const parts = [];
    const units = [
      { value: duration.years(), single: "common.year", plural: "common.years" },
      { value: duration.months(), single: "common.month", plural: "common.months" },
      { value: duration.days(), single: "common.dayText", plural: "common.daysText" },
      { value: duration.hours(), single: "common.hourText", plural: "common.hoursText" },
      { value: duration.minutes(), single: "common.minuteText", plural: "common.minutesText" },
      { value: duration.seconds(), single: "common.secondText", plural: "common.secondsText" }
    ];
    units.forEach(({ value, single, plural }) => {
      if (value > 0) {
        const text = value === 1 ? S.getLocaleText(single) : S.getLocaleText(plural);
        parts.push(`${value} ${text}`);
      }
    });
    return parts.join(' ');
  }

  render() {
    const { cooldown } = this.state;
    const { ctrCls, widgetTitle, user, children } = this.props;
    const cacheTll = this.getHumanizedText(Skilltron.app.AppHelper.getTtlForApiResponseCaching());
    const title = widgetTitle != null && widgetTitle.length > 0 ? S.getLocaleText("common.cacheRefresh.titleWithWidgetName").format(widgetTitle, cacheTll) : S.getLocaleText("common.cacheRefresh.title").format(cacheTll);
    
    if(!user.isApiResponseCachingEnabled()) {
      return children;
    }

    return (
      <div>
        <div className={`cache-refresh-container ${ctrCls}`}>
          <span className='title'>{title}</span>
          <SkilltronUI.util.Tooltip message={cooldown > 0 ?  S.getLocaleText("common.cacheRefresh.disabledText").format(cooldown) : S.getLocaleText("common.cacheRefresh.refreshContent")} position={"bottom"} ctrCls={`menu-items `}>
            <AppButton 
                buttonLabel={S.getLocaleText("common.refreshButton")}
                buttonCls="cta-button"
                buttonIconCls="icon-refresh" 
                isNewIcon={true} 
                disabled={cooldown > 0} 
                clickHandler={this.handleRefreshClick}
            />
          </SkilltronUI.util.Tooltip>
        </div>

        {children}
      </div>
    );
  }
}

CacheRefreshWrapper.propTypes = {
    ctrCls: PropTypes.string,
    widgetTitle: PropTypes.string,
    componentId: PropTypes.string,
    children: PropTypes.node,
}

CacheRefreshWrapper.defaultProps = {
    ctrCls: '',
    widgetTitle: '',
    componentId: '',
    children: null,
}
export default CacheRefreshWrapper;
