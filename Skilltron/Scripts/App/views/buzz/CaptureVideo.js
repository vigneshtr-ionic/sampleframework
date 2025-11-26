/**
 * Created by ragu on 21-10-2016.
 */
Skilltron.app.AppHelper.reactNamespace("SkilltronUI.view.buzz");

SkilltronUI.view.buzz.CaptureVideo = React.createClass({
    notificationCountTimer: null,
    videoPlayer: null,

    propTypes: {
        mediaType: React.PropTypes.number.isRequired,
        onStartRecord: React.PropTypes.func,
        onStop: React.PropTypes.func,
        onDismiss: React.PropTypes.func,
        timerSecs: React.PropTypes.number
    },

    getDefaultProps: function () {
        return {
            onStartRecord: Utils.emptyFn,
            onStop: Utils.emptyFn,
            timerSecs: 30
        };
    },

    getInitialState: function () {
        return {
            viewState: 1,  // 1 - Recording not started 2 - Recording in progress 3 - Recording paused 4 - Recording stopped 5 - Countdown Timer
            recordedChunks: [],
            countdownTime: 3,
            timerSecs: this.props.timerSecs,
            recordedSrc: '',
            mediaRecorder: null,
            localStream: null,
            isRestarted: false
        };
    },

    componentDidMount: function () {
        this.initMediaRecorder();
    },

    componentWillUnmount: function () {
        console.log('will unmount');
        var mediaRecorder = this.state.mediaRecorder;
        if (mediaRecorder && mediaRecorder.state !== "inactive") {
            mediaRecorder.stop();
        }
        this.stopMediaStream();
        this.killTimer();
    },

    componentDidUnMount: function () {
        console.log('Did unmount');
    },

    initMediaRecorder: function () {
        this.setState({
            viewState: 1,
            timerSecs: this.props.timerSecs,
            recordedSrc: ''
        });
        navigator.getUserMedia = navigator.getUserMedia || navigator.webkitGetUserMedia || navigator.mozGetUserMedia || navigator.msGetUserMedia;
        var constraints = {
            "audio": true,
            "video": (this.props.mediaType === Skilltron.model.MediaTypes.VIDEO)
        };//Chrome
        if (typeof MediaRecorder === 'undefined' || !navigator.getUserMedia) {
        } else {
            navigator.getUserMedia(constraints, this.recordVideoProcess, this.errorOnVideoUpdate);
        }
    },

    recordVideoProcess: function (stream) {
        this.previewPlayer = this.refs.previewPlayer;
        var mimeType = (this.props.mediaType === Skilltron.model.MediaTypes.VIDEO) ? (MediaRecorder.isTypeSupported("video/mpeg4") ? 'video/mpeg4' : 'video/webm;codecs=vp9') : "audio/wav";
        // var options = {mimeType: mimeType};
        if (this.state.viewState === 1 || this.state.isRestarted === true) {
            var mediaRecorder = new MediaRecorder(stream);
            this.setState({
                mediaRecorder: mediaRecorder,
                mimeType: mimeType,
                localStream: stream
            });

            if (typeof this.previewPlayer !== 'undefined') {
                this.previewPlayer.src = null;
                try {
                    this.previewPlayer.srcObject = stream;
                } catch (error) {
                    this.previewPlayer.src = window.URL.createObjectURL(stream);
                }
                this.previewPlayer.load();
                this.previewPlayer.controls = false;
                this.previewPlayer.play();
            }
            if (this.props.mediaType === Skilltron.model.MediaTypes.AUDIO) {
                this.showVisualizer(stream);
            }
        }
    },

    showVisualizer: function (stream) {
        //set up the different audio nodes we will use for the app
        var audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        var analyser = audioCtx.createAnalyser();
        analyser.minDecibels = -90;
        analyser.maxDecibels = -10;
        analyser.smoothingTimeConstant = 0.85;

        var distortion = audioCtx.createWaveShaper();
        var gainNode = audioCtx.createGain();
        var biquadFilter = audioCtx.createBiquadFilter();
        var convolver = audioCtx.createConvolver();

        var canvas = document.querySelector('.visualizer');
        var canvasCtx = canvas.getContext("2d");
        WIDTH = canvas.width;
        HEIGHT = canvas.height;
        var source = audioCtx.createMediaStreamSource(stream);
        source.connect(analyser);
        analyser.connect(distortion);
        distortion.connect(biquadFilter);
        biquadFilter.connect(convolver);
        convolver.connect(gainNode);
        gainNode.connect(audioCtx.destination);

        analyser.fftSize = 256;
        var bufferLength = analyser.frequencyBinCount;
        var dataArray = new Uint8Array(bufferLength);

        canvasCtx.clearRect(0, 0, WIDTH, HEIGHT);

        function draw() {
            var drawVisual = requestAnimationFrame(draw);

            analyser.getByteFrequencyData(dataArray);

            canvasCtx.fillStyle = 'rgb(0, 0, 0)';
            canvasCtx.fillRect(0, 0, WIDTH, HEIGHT);

            var barWidth = (WIDTH / bufferLength) * 2.5;
            var barHeight;
            var x = 0;

            for (var i = 0; i < bufferLength; i++) {
                barHeight = dataArray[i];

                canvasCtx.fillStyle = 'rgb(' + (barHeight + 100) + ',50,50)';
                canvasCtx.fillRect(x, HEIGHT - barHeight / 2, barWidth, barHeight / 2);

                x += barWidth + 1;
            }
        }

        draw();
    },

    startMediaRecording: function () {
        var recordChunks = [];
        var mediaRecorder = this.state.mediaRecorder;
        mediaRecorder.start();
        var me = this;
        var durationUntilPause = 0;
        var startTime = new Date().valueOf();
        mediaRecorder.ondataavailable = function (element) { // Constantly called as recording happens
            //console.log('Inside ondataavailable handler: data size = ' + element.data.size);
            recordChunks.push(element.data);
        };

        mediaRecorder.onpause = function () { // called when pause is invoked
            durationUntilPause += (new Date().valueOf() - startTime);
            startTime = null;
        }

        mediaRecorder.onresume = function () { // called when resume recording is invoke
            startTime = new Date().valueOf();
        }

        mediaRecorder.onstop = function () { // Call when recorder.stop() is invoked
            this.previewPlayer = me.refs.previewPlayer;
            var blobType = { type: me.state.mimeType };
            var blob = new Blob(recordChunks, blobType);
            var mediaDurationInSec = (durationUntilPause + (startTime != null ? new Date().valueOf() - startTime : 0)) / 1000;
            me.props.onStop(blob, mediaDurationInSec);
            recordChunks = [];
            var videoURL = window.URL.createObjectURL(blob);
            me.setState({
                recordedSrc: videoURL
            });
            if (typeof this.previewPlayer !== 'undefined') {
                me.previewPlayer.pause();
                me.previewPlayer.srcObject = null;
                me.previewPlayer.src = videoURL;
                me.previewPlayer.load();
                me.previewPlayer.controls = true;
            }
        };
    },

    startRecording: function () {
        var me = this;
        this.setState({
            viewState: 5,
            countdownTime: 3
        }, function () {
            me.invokeAfterdelay(function () {
                me.setState({
                    viewState: 5,
                    countdownTime: 2
                }, function () {
                    me.invokeAfterdelay(function () {
                        me.setState({
                            viewState: 5,
                            countdownTime: 1
                        }, function () {
                            me.invokeAfterdelay(function () {
                                me.setState({
                                    viewState: 2
                                }, function () {
                                    me.startRecordingTimer();
                                    this.startMediaRecording();
                                });
                            }, 1000);
                        });
                    }, 1000);
                });
            }, 1000);
        });

    },

    startRecordingTimer: function () {
        // create a periodic action timer for 30 secs
        // OnTick, call setState with ticking seconds value
        // OnEnd, call setState with rec stop
        if (this.notificationCountTimer === null) {
            this.notificationCountTimer = new Heuristix.PeriodicActionTimer({
                periodicAction: this.displayRecordingTimer,
                scope: this,
                actionInterval: 1
            });
            this.notificationCountTimer.start();
        }
    },

    displayRecordingTimer: function () {
        var timerSecs = this.state.timerSecs - 1;
        if (timerSecs > 0) {
            this.setState({
                timerSecs: timerSecs
            });
        } else {
            this.stopRecording();
        }
    },

    killTimer: function () {
        if (this.notificationCountTimer !== null) {
            this.notificationCountTimer.kill();
            this.notificationCountTimer = null;
        }
    },

    pauseRecording: function () {
        var mediaRecorder = this.state.mediaRecorder;
        if (typeof this.previewPlayer !== 'undefined') {
            this.previewPlayer.pause();
        }
        mediaRecorder.pause();
        this.killTimer();
        this.setState({
            viewState: 3
        });
    },

    stopRecording: function () {
        var mediaRecorder = this.state.mediaRecorder;
        mediaRecorder.stop();
        this.killTimer();
        this.stopMediaStream();
        this.setState({
            viewState: 4,
            timerSecs: 0
        });
    },

    resumeRecording: function () {
        var mediaRecorder = this.state.mediaRecorder;
        mediaRecorder.resume();
        this.startRecordingTimer();
        if (typeof this.previewPlayer !== 'undefined') {
            this.previewPlayer.play();
        }
        this.setState({
            viewState: 2
        });
    },

    restartRecording: function () {
        /*if (typeof this.previewPlayer != 'undefined') {
         this.previewPlayer.src = "";
         this.previewPlayer.load();
         }
         this.props.onStop(null);
         this.props.onStartRecord();*/
        this.props.onStop(null);
        this.props.onStartRecord();
        var me = this;
        this.initMediaRecorder();
        this.setState({
            isRestarted: true
        })
        this.invokeAfterdelay(function () {
            me.startRecording();
        }, 600);
    },

    stopMediaStream: function () {
        var stream = this.state.localStream;
        var tracks = [];
        if (stream !== null) {
            tracks = stream.getTracks();
            if (tracks.length > 0) {
                stream.getTracks().forEach(function (track) {
                    track.stop()
                });
            }
            stream = null;
        }
        this.setState({
            localStream: stream
        });
    },

    render: function () {
        var isMobileDevice = Heuristix.support.isMobilePhone();
        var recordBtnCls = (isMobileDevice) ? "icon-only" : "";

        var recordingControls = "", recordingProgressControls = "";
        if (this.state.viewState === 1) {
            if (this.state.mediaRecorder !== null) {
                recordingProgressControls = (
                    <div className="recordingControl overlay-transparent start-record">
                        <div className="col-sm-6 lblButton"
                            onClick={this.startRecording}>{S.getLocaleText("assignmentView.attachView.captureVideo.recordButtonLabel")}</div>
                        <div className="col-sm-6 lblButton"
                            onClick={this.onDiscard}> {S.getLocaleText("assignmentView.attachView.captureVideo.discardButtonLabel")}</div>
                    </div>);
            } else {
                recordingControls = (
                    <div className="overlay-transparent">
                        <div className="recording-overlay error">
                            {S.getLocaleText("assignmentView.attachView.captureVideo.invalidBrowser")}
                            <AppButton buttonCls="" buttonIconCls="icon-close-delete"
                                buttonLabel={S.getLocaleText("common.dismissButton")}
                                clickHandler={this.onDiscard} />
                        </div>
                    </div>);
            }
        } else if (this.state.viewState === 2) {
            recordingProgressControls = (
                <div className="recordingControl overlay-transparent">
                    <span className="record-blink" />
                    <span className="record-timer">{Date.formatToTimeString(this.state.timerSecs * 1000)}</span>
                    <AppButton buttonCls={"pause-record " + recordBtnCls} buttonIconCls="icon-pause_s"
                        clickHandler={this.pauseRecording} />
                    <AppButton buttonCls={"stop-record " + recordBtnCls} buttonIconCls="icon-stop_s"
                        clickHandler={this.stopRecording} />
                </div>);
        } else if (this.state.viewState === 3) {
            recordingProgressControls = (
                <div className="recordingControl overlay-transparent">
                    <span className="record-blink paused" />
                    <span className="record-timer">{Date.formatToTimeString(this.state.timerSecs * 1000)}</span>
                    <AppButton buttonCls={"pause-record " + recordBtnCls} buttonIconCls="icon-play_s"
                        clickHandler={this.resumeRecording} />
                    <AppButton buttonCls={"stop-record " + recordBtnCls} buttonIconCls="icon-stop_s"
                        clickHandler={this.stopRecording} />
                </div>);
        } else if (this.state.viewState === 4) {
            recordingProgressControls = (
                <div className="recordingControl overlay-transparent start-record">
                    <div className="col-sm-6 lblButton"
                        onClick={this.restartRecording}>{S.getLocaleText("assignmentView.attachView.captureVideo.rerecord")}</div>
                    <div className="col-sm-6 lblButton"
                        onClick={this.props.onDismiss}> {S.getLocaleText("assignmentView.attachView.captureVideo.discardButtonLabel")}</div>
                </div>);
        } else if (this.state.viewState === 5) {
            var secondString = S.getLocaleText("common.seconds");
            if (this.state.countdownTime === 1)
                secondString = S.getLocaleText("common.second");
            recordingControls = (
                <div className={"overlay-transparent count-" + this.state.countdownTime}>
                    <div className="recording-overlay">
                        {S.getLocaleText("assignmentView.attachView.captureVideo.recordStartInProgress")}<span
                            className="record-countdown"> {this.state.countdownTime}</span> {secondString}...
                    </div>
                </div>);
            recordingProgressControls = (
                <div className="recordingControl overlay-transparent start-record">
                    {S.getLocaleText("assignmentView.attachView.captureVideo.startInProgress")}
                </div>);
        } else {
            recordingControls = S.getLocaleText("assignmentView.attachView.captureVideo.browserNotSupported");
        }

        var visualizer = "", previewPlayer = "", audioPlayerCls = "";
        if (this.props.mediaType === Skilltron.model.MediaTypes.AUDIO) {
            audioPlayerCls = "audio-player";
            visualizer = <canvas className="visualizer" />;
            if (this.state.recordedSrc !== "") {
                visualizer = "";
                previewPlayer =
                    <SkilltronUI.view.buzz.AudioPlayer audioSource={this.state.recordedSrc} showToolTip={false}
                        showVisualizer={false} />;
            }
        } else {
            var mutedObj = {};
            if (this.state.viewState !== 4) {
                mutedObj.muted = "muted";
            }
            previewPlayer = <video ref="previewPlayer" {...mutedObj} className="video-element" />;
        }

        var recordingControlsContainerCls = (recordingControls === "") ? "hide" : "show";

        return (
            <div className={"col-xs-12 buzz-comment-form text-uppercase media-comment-form " + audioPlayerCls}>
                <div className="media-inner">
                    {visualizer}
                    {previewPlayer}
                    <div className={"recording-controls-container " + recordingControlsContainerCls}>
                        {recordingControls}
                    </div>
                    {recordingProgressControls}
                </div>
            </div>);
    },

    componentDidUpdate: function () {

    },

    onDiscard: function () {
        this.stopMediaStream();
        this.props.onDismiss();
    },

    errorOnVideoUpdate: function (error) {
        console.log(error);
    },

    invokeAfterdelay: function (f, delay) {
        setTimeout(f, delay);
    }
});