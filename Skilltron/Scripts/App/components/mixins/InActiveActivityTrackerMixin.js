var INACTIVITY_TIMEOUT_MS = 10 * 60 * 1000; // 10 minutes(min/sec/ms)
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.mixin");

SkilltronUI.mixin.InActiveActivityTrackerMixin = {

    getInitialState: function () {
        return {
            isTracking: false,  
            timeSpentStartTime: null,  
            actualTimeSpent: 0,    // In milliseconds
        };
    },

    componentWillUnmount: function() {
        this.cleanupActivityTimeTracker();
    },

    setupActivityTimeTracker: function() {
        this._ignoreVisibilityChange = false; 

        this.initiateInactivityTimer();

        document.addEventListener("visibilitychange", this.handleVisibilityChange);
        window.addEventListener("beforeunload", this.handleBeforeUnload);
        window.addEventListener("popstate", this.handlePopState);

        document.addEventListener("mousemove", this.resetInactivityTimer);
        document.addEventListener("keyup", this.resetInactivityTimer);
        document.addEventListener("keypress", this.resetInactivityTimer);
        document.addEventListener("keydown", this.resetInactivityTimer);
        document.addEventListener("click", this.resetInactivityTimer);
        document.addEventListener("scroll", this.resetInactivityTimer);
        if (!document.hidden) {
            this.resumeTimeTracking();
        }
    },

    cleanupActivityTimeTracker: function() {
        document.removeEventListener("visibilitychange", this.handleVisibilityChange);
        window.removeEventListener("beforeunload", this.handleBeforeUnload);
        window.removeEventListener("popstate", this.handlePopState);

        document.removeEventListener("mousemove", this.resetInactivityTimer);
        document.removeEventListener("keyup", this.resetInactivityTimer);
        document.removeEventListener("keypress", this.resetInactivityTimer);
        document.removeEventListener("keydown", this.resetInactivityTimer);
        document.removeEventListener("click", this.resetInactivityTimer);
        document.removeEventListener("scroll", this.resetInactivityTimer);

        if (this.state && this.state.inactivityTimer) {
            clearTimeout(this.state.inactivityTimer);
            this.setState({ inactivityTimer: null });
        }
    },

    initiateInactivityTimer: function() {
        this.resetInactivityTimer();
    },

    resetInactivityTimer: function() {
        var me = this;

        if (me.state && me.state.inactivityTimer) {
            clearTimeout(me.state.inactivityTimer);
        }

        var inactivityTimer = setTimeout(function() {
            me.pauseTimeTracking('inactive');
        }, INACTIVITY_TIMEOUT_MS);

        me.setState({ inactivityTimer: inactivityTimer });
    },

    handleVisibilityChange: function() {
        if (this._ignoreVisibilityChange) {
        return;
    }
        if (document.hidden) {
            this.pauseTimeTracking();
        }
        else {
            this.resumeTimeTracking();
        }
    },

    handleBeforeUnload: function() {
        this.pauseTimeTracking();
    },

    handlePopState: function() {
        this.pauseTimeTracking();
    },

    calculateTimeSpent: function(now) {
         var me = this;
        let currentTimeSpent = now - me.state.timeSpentStartTime;
        let totalTimeSpent = me.state.actualTimeSpent + currentTimeSpent; 
        return totalTimeSpent;
    },

    pauseTimeTracking: function(visibilityChangeName = null) {
        var me = this;
        if(me.state.isTracking){
            
            const now = new Date().valueOf();
            let totalTimeSpent = this.calculateTimeSpent(now);

            if (typeof me.onPauseTracking === "function") {
                me.onPauseTracking(now);
            }

            if (typeof me.onPauseTrackingInterActive === "function") {
                me.onPauseTrackingInterActive(visibilityChangeName);
            }


             me.setState({
                isTracking: false,
                timeSpentStartTime: null,
                actualTimeSpent: totalTimeSpent
            });
           
        }
    },

    resumeTimeTracking: function() {
        var me = this;
        if(!me.state.isTracking){
            const now = new Date().valueOf();

            // Delegate resume handling to component
            if (typeof me.onResumeTracking === "function") {
                me.onResumeTracking(now);
            }

            me.setState({
                isTracking: true,
                timeSpentStartTime: now
            })
             
        }
    },

    computeTimeSpent: function() {
        var me = this;
        const now = new Date().valueOf();
        let currentTimeSpent = now - me.state.timeSpentStartTime;
            let totalTimeSpent = me.state.actualTimeSpent + currentTimeSpent; 
            return totalTimeSpent;
    },
    
    handleTimeTrackingOnSubmit: function() {
            var me = this;
            let now = new Date().valueOf();
            let totalTimeSpent;
            if(me.state.isTracking) {
                totalTimeSpent = this.computeTimeSpent();
            }
            else {
                totalTimeSpent =  me.state.actualTimeSpent;
            }
            me.setState({
                timeSpentStartTime: me.state.isTracking ? now : null,
                actualTimeSpent: totalTimeSpent,
            }); 
            return totalTimeSpent;
    }
};
