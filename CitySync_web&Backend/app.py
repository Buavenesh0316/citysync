from flask import Flask, render_template, request, redirect, session
import mysql.connector
import pickle
from flask import Response
import os
from werkzeug.utils import secure_filename
from flask import jsonify
from flask_cors import CORS
from tensorflow.keras.models import load_model
import numpy as np
from datetime import datetime
import requests as req


app = Flask(__name__)
app.secret_key = 'citysync_secret'
CORS(app)

# ✅ Load AI model
model = pickle.load(open("ai_model.pkl", "rb"))
vectorizer = pickle.load(open("vectorizer.pkl", "rb"))

priority_model = load_model("ai/priority_model.keras")
priority_classes = pickle.load(open("ai/priority_classes.pkl", "rb"))

# ✅ DB connection
db = mysql.connector.connect(
    host="localhost",
    user="root",
    password="Buva@0316",
    database="citysync",
    autocommit=True
)

def new_db():
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="Buva@0316",
        database="citysync",
        autocommit=True
    )

TOMTOM_KEY = 'qipp1IocDYzc3xVKNxksBxtg26Oblkrn'

db.ping(reconnect=True)
cursor = db.cursor()


def predict_priority(img_data):
    try:
        import io
        from PIL import Image
        img = Image.open(io.BytesIO(img_data)).convert('RGB').resize((128, 128))
        img_array = np.array(img) / 255.0
        img_array = np.expand_dims(img_array, axis=0)
        prediction = priority_model.predict(img_array, verbose=0)
        return priority_classes[np.argmax(prediction)]
    except Exception as e:
        print("Priority prediction error:", e)
        return "Medium"

def get_smart_recommendation(hour, routes):
    if not routes:
        return routes, '', ''

    # ── Remove metro_then_bus if metro_interchange exists ──────────
    if any(r['type'] == 'metro_interchange' for r in routes):
        routes = [r for r in routes if r['type'] != 'metro_then_bus']

    # ── Sort routes by priority ────────────────────────────────────
    type_priority = {
        'metro_only': 1,
        'metro_interchange': 2,
        'metro_then_bus': 3,
        'bus_only': 4,
        'suggestion': 5
    }
    routes.sort(key=lambda r: type_priority.get(r['type'], 99))

    # Metro last service is around 10pm
    metro_available = hour < 22 and hour >= 5
    has_metro = any(r['type'] in ['metro_only', 'metro_then_bus', 'metro_interchange'] for r in routes)

    if not metro_available:
        time_label = "🌙 Night Hours"
        tip = "Metro closed. Bus is your best option now."
        preferred = 'bus_only'
    elif has_metro:
        time_label = "🚇 Metro Available"
        tip = "Metro recommended — fastest & no traffic!"
        if any(r['type'] == 'metro_only' for r in routes):
            preferred = 'metro_only'
        elif any(r['type'] == 'metro_interchange' for r in routes):
            preferred = 'metro_interchange'
        else:
            preferred = 'metro_then_bus'
    else:
        time_label = "🚌 Bus Route"
        tip = "No direct metro. Bus is your best option."
        preferred = 'bus_only'

    for route in routes:
        if route['type'] == preferred:
            route['ai_recommended'] = True
            route['label'] = '⭐ AI Pick — ' + route['label']
        else:
            route['ai_recommended'] = False

    return routes, time_label, tip


# =========================
# 🏠 Home Page
# =========================
@app.route('/')
def index():
    return render_template("login.html")


# =========================
# 🔐 Signup
# =========================
@app.route('/signup', methods=['POST'])
def signup():
    name = request.form['name']
    email = request.form['email']
    password = request.form['password']
    role = request.form['role']

    query = "INSERT INTO users (name, email, password, role) VALUES (%s, %s, %s, %s)"
    db.ping(reconnect=True); db.ping(reconnect=True); db.ping(reconnect=True); cursor.execute(query, (name, email, password, role))
    db.commit()

    return "Signup Successful!"

@app.route('/register')
def register():
    return render_template("register.html")



@app.route('/api/complaint', methods=['POST'])
def api_complaint():
    try:
        user_id = request.form.get('user_id')
        description = request.form.get('description')
        location = request.form.get('location')
        latitude = request.form.get('lat')
        longitude = request.form.get('lon')

        image_file = request.files.get('image')
        image_data = image_file.read() if image_file and image_file.filename else None

        # ── AI Predictions ──────────────────
        text = [description.lower()]
        vector = vectorizer.transform(text)
        category = model.predict(vector)[0]
        print("MOBILE CATEGORY PREDICTED:", category)

        priority = predict_priority(image_data) if image_data else "Medium"
        print("MOBILE PRIORITY PREDICTED:", priority)

        db.ping(reconnect=True)
        cursor.execute("""
            INSERT INTO complaints
            (user_id, description, category, priority, status, location, latitude, longitude, image)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
        """, (
            user_id, description, category, priority,
            'Pending', location, latitude, longitude, image_data
        ))
        db.commit()

        return jsonify({"success": True, "message": "Complaint submitted successfully"})

    except Exception as e:
        db.rollback()
        print("Complaint insert error:", repr(e))
        return jsonify({"success": False, "message": str(e)}), 500

@app.route('/api/submit_complaint', methods=['POST'])
def api_submit_complaint():
    try:
        user_id = request.form.get('user_id')
        description = request.form.get('description')
        category = request.form.get('category')
        priority = request.form.get('priority')
        location = request.form.get('location')
        latitude = request.form.get('lat')
        longitude = request.form.get('lon')

        image_file = request.files.get('image')
        image_data = None

        if image_file and image_file.filename:
            image_data = image_file.read()

        db.ping(reconnect=True); cursor.execute("""
            INSERT INTO complaints
            (user_id, description, category, priority, status, location, latitude, longitude, image, feedback, assigned_to, staff_phone)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
        """, (
            user_id,
            description,
            category,
            priority,
            'Pending',
            location,
            latitude,
            longitude,
            image_data,
            None,
            None,
            None
        ))

        db.commit()

        return jsonify({
            "success": True,
            "message": "Complaint submitted successfully"
        })

    except Exception as e:
        db.rollback()
        print("Complaint insert error:", repr(e))
        return jsonify({
            "success": False,
            "message": f"Database insert failed: {e}"
        }), 500

# =========================
# 🔑 Login
# =========================
@app.route('/login', methods=['GET', 'POST'])
def login():

    if request.method == 'POST':

        phone = request.form['phone']
        password = request.form['password']

        # ==================================================
        # 🔥 SUPER ADMIN LOGIN
        # ==================================================
        db.ping(reconnect=True); cursor.execute(
            """
            SELECT * FROM super_admins
            WHERE phone=%s AND password=%s
            """,
            (phone, password)
        )

        super_admin = cursor.fetchone()

        if super_admin:
            return redirect('/super_admin')

        # ==================================================
        # 🔥 DEPARTMENT ADMIN LOGIN
        # ==================================================
        db.ping(reconnect=True); cursor.execute(
            """
            SELECT * FROM dept_admins
            WHERE phone=%s AND password=%s
            """,
            (phone, password)
        )

        dept_admin = cursor.fetchone()

        if dept_admin:

            # department column
            department = dept_admin[4]

            return redirect(f'/dept_admin/{department}')

        # ==================================================
        # 🔥 STAFF LOGIN
        # ==================================================
        db.ping(reconnect=True); cursor.execute(
            """
            SELECT * FROM providers
            WHERE phone=%s AND password=%s
            """,
            (phone, password)
        )

        provider = cursor.fetchone()

        if provider:
            return redirect(f'/provider_dashboard/{phone}')

        # ==================================================
        # 🔥 USER LOGIN
        # ==================================================
        db.ping(reconnect=True); cursor.execute(
            """
            SELECT * FROM users
            WHERE email=%s AND password=%s
            """,
            (phone, password)
        )

        user = cursor.fetchone()

        if user:
            session['user_id'] = user[0]
            session['name'] = user[1]
            return redirect('/home')

    # ==================================================
    # ❌ INVALID LOGIN
    # ==================================================
    return "Invalid Login"

    return render_template("login.html")

@app.route('/home')
def home():
    name = session.get('name', 'User')
    return render_template('home.html', name=name)

@app.route('/api/login', methods=['POST'])
def api_login():
    data = request.get_json()
 
    phone = data.get('phone')
    email = data.get('email')
    password = data.get('password')
 
    # Use whichever identifier was sent
    identifier = phone or email
 
    # ── Super Admin ───────────────────────────────────────────────
    db.ping(reconnect=True); db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM super_admins WHERE phone=%s AND password=%s",
        (identifier, password)
    )
    admin = cursor.fetchone()
    if admin:
        return jsonify({
            "success": True,
            "role": "super_admin",
            "user_id": str(admin[0]),   # ← ADDED
            "name": admin[1],
            "phone": admin[2] if len(admin) > 2 else ""
        })
 
    # ── Department Admin ──────────────────────────────────────────
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM dept_admins WHERE phone=%s AND password=%s",
        (identifier, password)
    )
    dept_admin = cursor.fetchone()
    if dept_admin:
        return jsonify({
            "success": True,
            "role": "dept_admin",
            "user_id": str(dept_admin[0]),   # ← ADDED
            "name": dept_admin[1],
            "phone": dept_admin[2] if len(dept_admin) > 2 else "",
            "department": dept_admin[4]
        })
 
    # ── Staff / Provider ──────────────────────────────────────────
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM providers WHERE phone=%s AND password=%s",
        (identifier, password)
    )
    staff = cursor.fetchone()
    if staff:
        return jsonify({
            "success": True,
            "role": "staff",
            "user_id": str(staff[0]),   # ← ADDED (was missing!)
            "name": staff[1],
            "phone": phone,
            "department": staff[4]
        })
 
    # ── Citizen / User ────────────────────────────────────────────
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM users WHERE email=%s AND password=%s",
        (identifier,password)
    )
    user = cursor.fetchone()
    if user:
        return jsonify({
            "success": True,
            "role": "user",
            "user_id": str(user[0]),   # ← already existed ✅
            "name": user[1]
        
        })
 
    return jsonify({
        "success": False,
        "message": "Invalid login credentials"
    }), 401


# =========================
# 📝 Complaint Page
# =========================
@app.route('/complaint')
def complaint():
    return render_template("complaint.html")


# =========================
# 👤 User Dashboard
# =========================
@app.route('/user_dashboard')
def user_dashboard():
    print("SESSION USER ID =", session.get('user_id'))
    db.ping(reconnect=True); cursor.execute("SELECT * FROM complaints WHERE user_id=%s AND status!='Closed'", (session.get('user_id', 1),))
    complaints = cursor.fetchall()

    return render_template("user.html", complaints=complaints)




# =========================
# 👨‍💼 Super --Admin Dashboard
# =========================

@app.route('/super_admin')
def super_admin():
    return render_template("super_admin.html")


# =========================
# 👨‍💼 DEPT --Admin Dashboard
# =========================
@app.route('/dept_admin/<department>')
def dept_admin(department):

    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM complaints WHERE category=%s AND status!='Closed'",
        (department,)
    )

    complaints = cursor.fetchall()

    return render_template(
        "dept_admin.html",
        complaints=complaints,
        department=department
    )

@app.route('/create_dept_admin_page')
def create_dept_admin():
    return render_template("create_dept_admin.html")

@app.route('/save_dept_admin', methods=['POST'])
def save_dept_admin():

    name = request.form['name']
    phone = request.form['phone']
    password = request.form['password']
    department = request.form['department']

    db.ping(reconnect=True); cursor.execute(
        """
        INSERT INTO dept_admins(name, phone, password, department)
        VALUES(%s, %s, %s, %s)
        """,
        (name, phone, password, department)
    )

    db.commit()

    return redirect('/super_admin')

#=========================
# 👨‍🔧 Add Department Staff
# =========================
@app.route('/add_provider', methods=['GET', 'POST'])
def add_provider():
    if request.method == 'POST':
        name = request.form['name']
        phone = request.form['phone']
        password = request.form['password']
        service_type = request.form['type']

        query = "INSERT INTO providers (name, phone, password, service_type) VALUES (%s, %s, %s, %s)"
        db.ping(reconnect=True); cursor.execute(query, (name, phone, password, service_type))
        db.commit()

        return "Department staff added successfully!"

    return render_template("add_provider.html")



# =========================
# ✅ Mark Completed
# =========================
@app.route('/complete/<int:cid>')
def complete(cid):
    query = "UPDATE complaints SET status='Completed' WHERE id=%s"
    db.ping(reconnect=True); cursor.execute(query, (cid,))
    db.commit()

    return redirect('/admin')


# =========================
# 💬 Feedback
# =========================
@app.route('/feedback/<int:cid>', methods=['GET', 'POST'])
def feedback(cid):
    if request.method == 'POST':
        fb = request.form['feedback']

        query = """
        UPDATE complaints 
        SET feedback=%s, work_status='Done' 
        WHERE id=%s
        """
        db.ping(reconnect=True); cursor.execute(query, (fb, cid))
        db.commit()

        return "Feedback submitted!"

    return render_template("feedback.html", cid=cid)



@app.route('/add_staff/<department>')
def add_staff(department):
    return render_template(
        "add_staff.html",
        department=department
    )

@app.route('/submit_feedback/<int:id>', methods=['POST'])
def submit_feedback(id):
    feedback = request.form['feedback']

    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET feedback=%s WHERE id=%s",
        (feedback, id)
    )
    db.commit()

    return redirect('/admin')

@app.route('/save_staff', methods=['POST'])
def save_staff():

    name = request.form['name']
    phone = request.form['phone']
    password = request.form['password']
    department = request.form['department']

    db.ping(reconnect=True); cursor.execute(
        """
        INSERT INTO providers(name, phone, password, department)
        VALUES(%s, %s, %s, %s)
        """,
        (name, phone, password, department)
    )

    db.commit()

    return redirect(f"/dept_admin/{department}")



# =========================
# 👨‍🔧 Department Dashboard
# =========================
@app.route('/provider_dashboard/<phone>')
def provider_dashboard(phone):

    db.ping(reconnect=True); cursor.execute("SELECT * FROM providers WHERE phone=%s", (phone,))
    provider = cursor.fetchone()
    service_type = provider[4]

    # 🆕 NEW (not assigned)
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM complaints WHERE category=%s AND assigned_to IS NULL AND status!='Closed'",
        (service_type,)
    )
    new_complaints = cursor.fetchall()

    # 🔧 MY WORK (assigned to this staff)
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM complaints WHERE staff_phone=%s AND status!='Closed'",
    (phone,)
    )
    my_complaints = cursor.fetchall()

    # 🔥 FIX: REMOVE IMAGE (BLOB) BEFORE SENDING TO HTML
    def remove_image(data):
        cleaned = []
        for row in data:
            row = list(row)
            row[9] = None   # remove image column
            cleaned.append(row)
        return cleaned

    new_complaints = remove_image(new_complaints)
    my_complaints = remove_image(my_complaints)

    return render_template(
        "provider.html",
        new_complaints=new_complaints,
        my_complaints=my_complaints,
        type=service_type,
        phone=phone
    )

@app.route('/complete_by_staff/<int:id>')
def complete_by_staff(id):
    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET status='Completed' WHERE id=%s",
        (id,)
    )
    db.commit()

    return redirect(request.referrer)

@app.route('/accept/<int:id>/<phone>')
def accept_complaint(id, phone):
    db.ping(reconnect=True); cursor.execute("SELECT name FROM providers WHERE phone=%s", (phone,))
    staff = cursor.fetchone()
    staff_name = staff[0]

    db.ping(reconnect=True); cursor.execute(
        """
        UPDATE complaints 
        SET assigned_to=%s, staff_phone=%s, status='In Progress'
        WHERE id=%s
        """,
        (staff_name, phone, id)
    )
    db.commit()

    return redirect(f"/provider_dashboard/{phone}")

@app.route('/confirm_done/<int:id>', methods=['POST'])
def confirm_done(id):
    feedback = request.form['feedback']

    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET status='Closed', feedback=%s WHERE id=%s",
        (feedback, id)
    )
    db.commit()

    return redirect('/user_dashboard')

# =========================
# 🤖 Submit Complaint + AI
# =========================
@app.route('/submit_complaint', methods=['POST'])
def submit_complaint():
    try:
        description = request.form['description']
        location = request.form['location']
        lat = request.form['lat']
        lon = request.form['lon']

        image = request.files.get('image')

        if image and image.filename != "":
            img_data = image.read()
        else:
            img_data = None

        text = [description.lower()]
        vector = vectorizer.transform(text)
        category = model.predict(vector)[0]

        priority = predict_priority(img_data) if img_data else "Medium"
        status = "Pending"

        print("INPUT:", description)
        print("PREDICTED:", category)

        db.ping(reconnect=True); cursor.execute(
            """
            INSERT INTO complaints
            (user_id, description, category, priority, status, location, latitude, longitude, image)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
            """,
            (session.get('user_id', 1), description, category, priority, status, location, lat, lon, img_data)
        )

        db.commit()

        return redirect('/complaint')   # ✅ MUST HAVE

    except Exception as e:
        return f"Error: {str(e)}"

@app.route('/image/<int:id>')
def get_image(id):

    db = mysql.connector.connect(
        host="localhost",
        user="root",
        password="Buva@0316",
        database="citysync"
    )
    
    db.ping(reconnect=True)
    cursor = db.cursor()
    
    db.ping(reconnect=True); cursor.execute(
        "SELECT image FROM complaints WHERE id=%s",
        (id,)
    )

    data = cursor.fetchone()

    cursor.close()
    db.close()

    return Response(data[0], mimetype='image/jpeg')


@app.route('/past_records')
def past_records():
    db.ping(reconnect=True); cursor.execute("SELECT * FROM complaints WHERE status='Closed'")
    data = cursor.fetchall()
    return render_template("past_records.html", complaints=data)


@app.route('/search', methods=['POST'])
def search():

    cid = request.form['id']

    # 🔥 Get searched closed complaint
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM complaints WHERE id=%s AND status='Closed'",
        (cid,)
    )

    search_result = cursor.fetchall()

    # 🔥 Get active complaints also
    db.ping(reconnect=True); cursor.execute(
        "SELECT * FROM complaints WHERE status!='Closed'"
    )

    complaints = cursor.fetchall()

    return render_template(
        "dept_admin.html",
        complaints=complaints,
        department="Department",
        search_result=search_result
    )


# ================================================================
# 📱 FLUTTER API ROUTES — Paste ALL of this above app.run() in app.py
# ================================================================

# ── Register ──────────────────────────────────────────────────────
@app.route('/api/signup', methods=['POST'])
def api_signup():
    data = request.get_json()
    name = data.get('name')
    email = data.get('email')
    password = data.get('password')
    role = data.get('role', 'user')
    db.ping(reconnect=True); cursor.execute(
        "INSERT INTO users (name, email, password, role) VALUES (%s, %s, %s, %s)",
        (name, email, password, role)
    )
    db.commit()
    return jsonify({'success': True, 'message': 'Registration successful'})


# ── User: Active complaints ───────────────────────────────────────
@app.route('/api/complaints/user/<int:user_id>', methods=['GET'])
def api_user_complaints(user_id):
    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, latitude, longitude,
                  feedback, assigned_to, staff_phone
           FROM complaints
           WHERE user_id=%s AND status NOT IN ('Closed','Confirmed')""",
        (user_id,)
    )
    rows = cursor.fetchall()
    complaints = []
    for r in rows:
        complaints.append({
            'id':             r[0],
            'user_id':        r[1],
            'description':    r[2],
            'category':       r[3],
            'priority':       r[4],
            'status':         r[5],
            'location':       r[6],
            'lat':            str(r[7]) if r[7] else None,
            'lon':            str(r[8]) if r[8] else None,
            'feedback':       r[9],
            'assigned_staff': r[10],
            'staff_contact':  r[11],
        })
    return jsonify({'success': True, 'complaints': complaints})


# ── User: Past / closed complaints ───────────────────────────────
@app.route('/api/complaints/past/<int:user_id>', methods=['GET'])
def api_past_complaints(user_id):
    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, latitude, longitude,
                  feedback, assigned_to, staff_phone
           FROM complaints
           WHERE user_id=%s AND status IN ('Closed','Confirmed','Completed')""",
        (user_id,)
    )
    rows = cursor.fetchall()
    complaints = []
    for r in rows:
        complaints.append({
            'id':             r[0],
            'user_id':        r[1],
            'description':    r[2],
            'category':       r[3],
            'priority':       r[4],
            'status':         r[5],
            'location':       r[6],
            'lat':            str(r[7]) if r[7] else None,
            'lon':            str(r[8]) if r[8] else None,
            'feedback':       r[9],
            'assigned_staff': r[10],
            'staff_contact':  r[11],
        })
    return jsonify({'success': True, 'complaints': complaints})


# ── User: Confirm work done ───────────────────────────────────────
@app.route('/api/confirm_done/<int:complaint_id>', methods=['POST'])
def api_confirm_done(complaint_id):
    data = request.get_json()
    feedback = data.get('feedback', '')
    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET status='Closed', feedback=%s WHERE id=%s",
        (feedback, complaint_id)
    )
    db.commit()
    return jsonify({'success': True, 'message': 'Complaint closed successfully'})


# ── User: Submit feedback ─────────────────────────────────────────
@app.route('/api/feedback', methods=['POST'])
def api_feedback():
    data = request.get_json()
    complaint_id = data.get('complaint_id')
    feedback = data.get('feedback', '')
    if complaint_id:
        db.ping(reconnect=True); cursor.execute(
            "UPDATE complaints SET feedback=%s WHERE id=%s",
            (feedback, complaint_id)
        )
        db.commit()
    return jsonify({'success': True, 'message': 'Feedback submitted'})


# ── Provider: Dashboard ───────────────────────────────────────────
@app.route('/api/provider/dashboard/<staff_id>', methods=['GET'])
def api_provider_dashboard(staff_id):
    phone = request.args.get('phone', '')
    db.ping(reconnect=True); cursor.execute("SELECT id, name, phone, password, department FROM providers WHERE phone=%s", (phone,))
    provider = cursor.fetchone()
    if not provider:
        return jsonify({'success': False, 'message': 'Provider not found'}), 404

    service_type = provider[4]  # department column

    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, latitude, longitude
           FROM complaints
           WHERE category=%s AND assigned_to IS NULL AND status NOT IN ('Closed','Confirmed')""",
        (service_type,)
    )
    new_rows = cursor.fetchall()

    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, latitude, longitude
           FROM complaints
           WHERE staff_phone=%s AND status NOT IN ('Closed','Confirmed')""",
        (phone,)
    )
    my_rows = cursor.fetchall()

    def to_dict(rows):
        return [{
            'id': r[0], 'user_id': r[1], 'description': r[2],
            'category': r[3], 'priority': r[4], 'status': r[5],
            'location': r[6],
            'lat': str(r[7]) if r[7] else None,
            'lon': str(r[8]) if r[8] else None,
        } for r in rows]

    return jsonify({
        'success': True,
        'new_complaints': to_dict(new_rows),
        'my_complaints':  to_dict(my_rows),
    })


# ── Provider: Accept complaint ────────────────────────────────────
@app.route('/api/accept/<int:complaint_id>', methods=['POST'])
def api_accept_complaint(complaint_id):
    data = request.get_json()
    phone = data.get('phone', '')
    db.ping(reconnect=True); cursor.execute("SELECT id, name FROM providers WHERE phone=%s", (phone,))
    provider = cursor.fetchone()
    if not provider:
        return jsonify({'success': False, 'message': 'Provider not found'}), 404
    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET assigned_to=%s, staff_phone=%s, status='In Progress' WHERE id=%s",
        (provider[1], phone, complaint_id)
    )
    db.commit()
    return jsonify({'success': True, 'message': 'Complaint accepted'})


# ── Provider: Mark completed ──────────────────────────────────────
@app.route('/api/complete_by_staff/<int:complaint_id>', methods=['POST'])
def api_complete_by_staff(complaint_id):
    db.ping(reconnect=True); cursor.execute(
        "UPDATE complaints SET status='Completed' WHERE id=%s",
        (complaint_id,)
    )
    db.commit()
    return jsonify({'success': True, 'message': 'Marked as completed'})


# ── Dept Admin: Complaints ────────────────────────────────────────
@app.route('/api/admin/complaints/<department>', methods=['GET'])
def api_dept_complaints(department):
    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, latitude, longitude,
                  assigned_to, staff_phone
           FROM complaints
           WHERE category=%s AND status NOT IN ('Closed','Confirmed')""",
        (department,)
    )
    rows = cursor.fetchall()
    complaints = [{
        'id': r[0], 'user_id': r[1], 'description': r[2],
        'category': r[3], 'priority': r[4], 'status': r[5],
        'location': r[6],
        'lat': str(r[7]) if r[7] else None,
        'lon': str(r[8]) if r[8] else None,
        'assigned_staff': r[9], 'staff_contact': r[10],
    } for r in rows]
    return jsonify({'success': True, 'complaints': complaints})


# ── Dept Admin: Search complaint ──────────────────────────────────
@app.route('/api/search/<int:complaint_id>', methods=['GET'])
def api_search_complaint(complaint_id):
    db.ping(reconnect=True); cursor.execute(
        """SELECT id, user_id, description, category, priority,
                  status, location, assigned_to, staff_phone
           FROM complaints WHERE id=%s""",
        (complaint_id,)
    )
    row = cursor.fetchone()
    if not row:
        return jsonify({'success': False, 'message': 'Complaint not found'}), 404
    return jsonify({'success': True, 'complaint': {
        'id': row[0], 'user_id': row[1], 'description': row[2],
        'category': row[3], 'priority': row[4], 'status': row[5],
        'location': row[6], 'assigned_staff': row[7], 'staff_contact': row[8],
    }})


# ── Super Admin: Stats ────────────────────────────────────────────
@app.route('/api/superadmin/stats', methods=['GET'])
def api_superadmin_stats():
    db.ping(reconnect=True); cursor.execute("SELECT COUNT(*) FROM complaints")
    total = cursor.fetchone()[0]
    db.ping(reconnect=True); cursor.execute("SELECT COUNT(*) FROM complaints WHERE status NOT IN ('Closed','Confirmed')")
    active = cursor.fetchone()[0]
    db.ping(reconnect=True); cursor.execute("SELECT COUNT(*) FROM complaints WHERE status IN ('Completed','Closed','Confirmed')")
    completed = cursor.fetchone()[0]
    db.ping(reconnect=True); cursor.execute("SELECT COUNT(*) FROM providers")
    staff = cursor.fetchone()[0]
    return jsonify({
        'success': True,
        'total_complaints':     total,
        'active_complaints':    active,
        'completed_complaints': completed,
        'total_staff':          staff,
    })


# ── Super Admin: Dashboard (dept admins) ─────────────────────────
@app.route('/api/superadmin/dashboard', methods=['GET'])
def api_superadmin_dashboard():
    # dept_admins: id, name, phone, password, department
    db.ping(reconnect=True); cursor.execute("SELECT id, name, phone, department FROM dept_admins")
    rows = cursor.fetchall()
    admins = [{'id': r[0], 'name': r[1], 'phone': r[2], 'department': r[3]} for r in rows]
    return jsonify({'success': True, 'dept_admins': admins})


# ── Super Admin: Create dept admin ────────────────────────────────
@app.route('/api/save_dept_admin', methods=['POST'])
def api_save_dept_admin():
    data = request.get_json()
    db.ping(reconnect=True); cursor.execute(
        "INSERT INTO dept_admins (name, phone, password, department) VALUES (%s, %s, %s, %s)",
        (data.get('name'), data.get('phone'), data.get('password'), data.get('department'))
    )
    db.commit()
    return jsonify({'success': True, 'message': f"{data.get('name')} added as dept admin"})


# ── Add Staff ─────────────────────────────────────────────────────
@app.route('/api/save_staff', methods=['POST'])
def api_save_staff():
    data = request.get_json()
    # providers: id, name, phone, password, department
    db.ping(reconnect=True); cursor.execute(
        "INSERT INTO providers (name, phone, password, department) VALUES (%s, %s, %s, %s)",
        (data.get('name'), data.get('phone'), data.get('password'), data.get('department'))
    )
    db.commit()
    return jsonify({'success': True, 'message': f"Staff {data.get('name')} created"})


# ── Add Provider ──────────────────────────────────────────────────
@app.route('/api/add_provider', methods=['POST'])
def api_add_provider():
    data = request.get_json()
    db.ping(reconnect=True); cursor.execute(
        "INSERT INTO providers (name, phone, password, department) VALUES (%s, %s, %s, %s)",
        (data.get('name'), data.get('phone'), data.get('password'), data.get('type'))
    )
    db.commit()
    return jsonify({'success': True, 'message': f"Provider {data.get('name')} created"})


# ── Add Service ───────────────────────────────────────────────────
@app.route('/api/add_service', methods=['POST'])
def api_add_service():
    data = request.get_json()
    db.ping(reconnect=True); cursor.execute(
        "INSERT INTO providers (name, phone, department) VALUES (%s, %s, %s)",
        (data.get('name'), data.get('phone'), data.get('type'))
    )
    db.commit()
    return jsonify({'success': True, 'message': f"Service {data.get('name')} added"})



#--Transport Module___

# ================================================================
# 🚌 CitySync — Module 2: Public Transport API Routes
# Add these to app.py before app.run()
# ================================================================

# ── Get all locations (for dropdown) ─────────────────────────────
# ================================================================
# 🚌 CitySync — Transport API Routes (Fixed DB Connection)
# Replace ALL transport routes in app.py with this
# ================================================================

def new_db():
    return mysql.connector.connect(
        host="localhost",
        user="root",
        password="Buva@0316",
        database="citysync",
        autocommit=True
    )


# ── Get all locations ─────────────────────────────────────────────
@app.route('/api/transport/locations', methods=['GET'])
def api_transport_locations():
    try:
        conn = new_db()
        cur = conn.cursor(buffered=True)
        cur.execute("SELECT location_name, area, nearest_metro, nearest_bus_stop FROM transport_locations ORDER BY location_name")
        rows = cur.fetchall()
        cur.close(); conn.close()
        locations = [{'name': r[0], 'area': r[1], 'nearest_metro': r[2], 'nearest_bus_stop': r[3]} for r in rows]
        return jsonify({'success': True, 'locations': locations})
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500


# ── Get all metro stations ────────────────────────────────────────
@app.route('/api/transport/metro', methods=['GET'])
def api_get_metro():
    try:
        conn = new_db()
        cur = conn.cursor(buffered=True)
        cur.execute("SELECT station_name, line_name, line_color, station_order, latitude, longitude FROM metro_stations ORDER BY line_name, station_order")
        rows = cur.fetchall()
        cur.close(); conn.close()
        stations = [{'name': r[0], 'line': r[1], 'color': r[2], 'order': r[3], 'lat': r[4], 'lon': r[5]} for r in rows]
        return jsonify({'success': True, 'stations': stations})
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500




@app.route('/api/traffic/check', methods=['POST'])
def api_check_traffic():
    data = request.get_json()
    src_lat = data.get('src_lat')
    src_lon = data.get('src_lon')
    dst_lat = data.get('dst_lat')
    dst_lon = data.get('dst_lon')
    
    TOMTOM_KEY = 'qipp1IocDYzc3xVKNxksBxtg26Oblkrn'
    
    try:
        # Get traffic flow for source area
        url = f'https://api.tomtom.com/traffic/services/4/flowSegmentData/relative/10/json?point={src_lat},{src_lon}&key={TOMTOM_KEY}'
        res = req.get(url, timeout=5)
        flow = res.json()
        
        current_speed = flow['flowSegmentData']['currentSpeed']
        free_flow_speed = flow['flowSegmentData']['freeFlowSpeed']
        
        # Calculate congestion ratio
        ratio = current_speed / free_flow_speed if free_flow_speed > 0 else 1
        
        if ratio >= 0.8:
            level = 'low'
            message = f'🟢 Traffic is LOW on your route! Roads are clear. Bus is a great option — expect normal travel time.'
            recommendation = 'bus'
        elif ratio >= 0.5:
            level = 'medium'
            message = f'🟡 Traffic is MODERATE on your route. Bus may be slightly delayed. Metro is faster if available.'
            recommendation = 'metro'
        else:
            level = 'high'
            message = f'🔴 Heavy traffic on roads! Bus will be slow. Take Metro for faster travel.'
            recommendation = 'metro'
        
        return jsonify({
            'success': True,
            'traffic_level': level,
            'current_speed': current_speed,
            'free_flow_speed': free_flow_speed,
            'congestion_ratio': round(ratio, 2),
            'message': message,
            'recommendation': recommendation
        })
        
    except Exception as e:
        return jsonify({
            'success': True,
            'traffic_level': 'unknown',
            'message': '🤖 Traffic data unavailable. Metro is always reliable!',
            'recommendation': 'metro'
        })


# ── Get all bus routes ────────────────────────────────────────────
@app.route('/api/transport/buses', methods=['GET'])
def api_get_buses():
    try:
        conn = new_db()
        cur = conn.cursor(buffered=True)
        search = request.args.get('search', '')
        if search:
            cur.execute(
                """SELECT route_no, route_name, start_point, end_point, stops, frequency, first_bus, last_bus
                   FROM bus_routes WHERE route_no LIKE %s OR start_point LIKE %s OR end_point LIKE %s
                   OR stops LIKE %s ORDER BY route_no""",
                (f'%{search}%', f'%{search}%', f'%{search}%', f'%{search}%')
            )
        else:
            cur.execute("SELECT route_no, route_name, start_point, end_point, stops, frequency, first_bus, last_bus FROM bus_routes ORDER BY route_no")
        rows = cur.fetchall()
        cur.close(); conn.close()
        buses = [{'route_no': r[0], 'route_name': r[1], 'start': r[2], 'end': r[3],
                  'stops': r[4].split(','), 'frequency': r[5], 'first_bus': r[6], 'last_bus': r[7]} for r in rows]
        return jsonify({'success': True, 'buses': buses})
    except Exception as e:
        return jsonify({'success': False, 'message': str(e)}), 500



# ── Smart Route Finder ────────────────────────────────────────────
# ================================================================
# CitySync — Smart Route Finder (Complete Rewrite)
# Replace api_find_route in app.py with this
# ================================================================

@app.route('/api/transport/route', methods=['POST'])
def api_find_route():
    try:
        conn = new_db()
        cur = conn.cursor(buffered=True)
        data = request.get_json()
        source = data.get('source', '').strip()
        destination = data.get('destination', '').strip()

        if not source or not destination:
            return jsonify({'success': False, 'message': 'Please enter source and destination'}), 400

        # ── Get source & destination info ─────────────────────────
        cur.execute(
            "SELECT location_name, nearest_metro, nearest_bus_stop, latitude, longitude FROM transport_locations WHERE location_name LIKE %s",
            (f'%{source}%',)
        )
        src = cur.fetchone()

        cur.execute(
            "SELECT location_name, nearest_metro, nearest_bus_stop, latitude, longitude FROM transport_locations WHERE location_name LIKE %s",
            (f'%{destination}%',)
        )
        dst = cur.fetchone()

        if not src or not dst:
            cur.close(); conn.close()
            return jsonify({'success': False, 'message': 'Location not found. Try a different name.'}), 404

        src_name, src_metro, src_bus, src_lat, src_lon = src
        dst_name, dst_metro, dst_bus, dst_lat, dst_lon = dst

        routes = []

        # ── Helper: get metro order ───────────────────────────────
        def get_metro_info(station):
            cur.execute(
                "SELECT station_order, line_name FROM metro_stations WHERE station_name = %s LIMIT 1",
                (station,)
            )
            return cur.fetchone()

        # ── Helper: bus between two stops ─────────────────────────
        def get_bus(from_stop, to_stop):
            cur.execute(
                "SELECT route_no, route_name, stops, frequency, minutes_per_stop FROM bus_routes WHERE stops LIKE %s AND stops LIKE %s LIMIT 1",
                (f'%{from_stop}%', f'%{to_stop}%')
            )
            return cur.fetchone()

        # ── Helper: bus time & fare ───────────────────────────────
        def bus_time_fare(stops_str, from_stop, to_stop, minutes_per_stop=6):
            all_stops = [s.strip() for s in stops_str.split(',')]
            try:
                src_idx = next(i for i, s in enumerate(all_stops) if from_stop.lower() in s.lower())
                dst_idx = next(i for i, s in enumerate(all_stops) if to_stop.lower() in s.lower())
                count = abs(dst_idx - src_idx)
            except:
                count = max(len(all_stops) // 3, 3)
            time = count * minutes_per_stop
            fare = max(10, count * 5)
            return count, fare, time

        # ── Helper: metro time & fare ─────────────────────────────
        def metro_time_fare(stops):
            km = stops * 1.5
            if km <= 2:
                fare = 10
            elif km <= 5:
                fare = 20
            elif km <= 12:
                fare = 30
            elif km <= 21:
               fare = 40
            else:
                fare = 50
            time = stops * 2 + 2
            return time, fare

        # ================================================================
        # ROUTE BUILDING LOGIC
        # ================================================================

        # Check if src_metro == dst_metro (same station = no metro needed)
        same_metro = (src_metro == dst_metro)

        # ── OPTION A: Full Metro Route (direct or interchange) ────
        if not same_metro:



            cur.execute(
                """SELECT s1.station_order, s2.station_order, s1.line_name
                   FROM metro_stations s1, metro_stations s2
                   WHERE s1.station_name = %s AND s2.station_name = %s
                   AND s1.line_name = s2.line_name""",
                (src_metro, dst_metro)
            )
            metro_direct = cur.fetchone()



            # A1: Direct metro (same line)
            best_interchange = None
            best_total_stops = 999

            l1 = None
            l2 = None

            for interchange in ['Chennai Central', 'Alandur']:
                cur.execute(
                    """SELECT s1.station_order, s2.station_order, s1.line_name
                       FROM metro_stations s1, metro_stations s2
                       WHERE s1.station_name = %s AND s2.station_name = %s
                       AND s1.line_name = s2.line_name""",
                   (src_metro, interchange)
                )
                l1 = cur.fetchone()

                

                if l1 and l2:
                    total = abs(l1[1] - l1[0]) + abs(l2[1] - l2[0])
                    if total < best_total_stops:
                        best_total_stops = total
                        best_interchange = (interchange, l1, l2)

            leg1 = best_interchange[1] if best_interchange else None
            leg2 = best_interchange[2] if best_interchange else None
            interchange_name = best_interchange[0] if best_interchange else 'Alandur'

            cur.execute(
                """SELECT s1.station_order, s2.station_order, s1.line_name
                   FROM metro_stations s1, metro_stations s2
                   WHERE s1.station_name = %s AND s2.station_name = %s
                   AND s1.line_name = s2.line_name""",
                ('Alandur', dst_metro)
            )
            leg2 = cur.fetchone()

            # ── Build: Bus to Metro → Metro → Metro to Bus ────────
            # Check if src is at metro station or needs bus to metro
            src_at_metro = (src_name == src_metro or src_bus == src_metro)
            dst_at_metro = (dst_name == dst_metro or dst_bus == dst_metro)

            # Bus from source to nearest metro
            src_to_metro_bus = None
            if not src_at_metro:
                src_to_metro_bus = get_bus(src_bus, src_metro)

            # Bus from destination metro to destination
            metro_to_dst_bus = None
            if not dst_at_metro:
                metro_to_dst_bus = get_bus(dst_metro, dst_bus)

            # ── A1: Direct metro route ────────────────────────────
            if metro_direct:
                stops = abs(metro_direct[1] - metro_direct[0])
                m_time, m_fare = metro_time_fare(stops)
                steps = []
                total_time = m_time
                total_fare = m_fare

                # Step 1: Bus to src metro (if needed)
                if src_to_metro_bus:
                    rno, rname, rstops, rfreq, mps = src_to_metro_bus
                    cnt, fare, t = bus_time_fare(rstops, src_bus, src_metro, mps or 6)
                    steps.append({'mode':'bus','icon':'🚌','from':src_name,'to':src_metro,
                        'route_no':rno,'time':f'{t} mins','fare':f'₹{fare}','frequency':rfreq,
                        'detail':f'Take Bus {rno} from {src_name} to {src_metro} metro station'})
                    steps.append({'mode':'walk','icon':'🚶','from':src_metro,'to':src_metro,
                        'time':'3 mins','fare':'₹0','detail':f'Walk to {src_metro} Metro Station'})
                    total_time += t + 3
                    total_fare += fare
                elif not src_at_metro:
                    steps.append({'mode':'walk','icon':'🚶','from':src_name,'to':src_metro,
                        'time':'5 mins','fare':'₹0','detail':f'Walk to {src_metro} Metro Station'})
                    total_time += 5

                # Step 2: Metro ride
                steps.append({'mode':'metro','icon':'🚇','from':src_metro,'to':dst_metro,
                    'line':metro_direct[2],'stops':stops,'time':f'{m_time} mins','fare':f'₹{m_fare}',
                    'detail':f'Take {metro_direct[2]} from {src_metro} to {dst_metro} ({stops} stops)'})

                # Step 3: Bus/Walk from dst metro (if needed)
                if metro_to_dst_bus:
                    rno, rname, rstops, rfreq, mps = metro_to_dst_bus
                    cnt, fare, t = bus_time_fare(rstops, dst_metro, dst_bus, mps or 6)
                    steps.append({'mode':'walk','icon':'🚶','from':dst_metro,'to':dst_metro,
                        'time':'3 mins','fare':'₹0','detail':f'Exit {dst_metro} Metro Station'})
                    steps.append({'mode':'bus','icon':'🚌','from':dst_metro,'to':dst_name,
                        'route_no':rno,'time':f'{t} mins','fare':f'₹{fare}','frequency':rfreq,
                        'detail':f'Take Bus {rno} from {dst_metro} to {dst_name}'})
                    total_time += t + 3
                    total_fare += fare
                elif not dst_at_metro:
                    steps.append({'mode':'walk','icon':'🚶','from':dst_metro,'to':dst_name,
                        'time':'5 mins','fare':'₹0','detail':f'Walk from {dst_metro} Metro to {dst_name}'})
                    total_time += 5

                routes.append({
                    'type': 'metro_only',
                    'label': '🚇 Metro Route',
                    'steps': steps,
                    'total_time': f'{total_time} mins',
                    'total_fare': f'₹{total_fare}',
                    'summary': f'Metro from {src_metro} to {dst_metro}'
                })

            # ── A2: Interchange route ─────────────────────────────
            elif leg1 and leg2:
                l1_stops = abs(leg1[1] - leg1[0])
                l2_stops = abs(leg2[1] - leg2[0])
                l1_time, l1_fare = metro_time_fare(l1_stops)
                l2_time, l2_fare = metro_time_fare(l2_stops)
                steps = []
                total_time = l1_time + l2_time + 5  # 5 min interchange
                total_fare = l1_fare + l2_fare

                # Bus to src metro
                if src_to_metro_bus:
                    rno, rname, rstops, rfreq, mps = src_to_metro_bus
                    cnt, fare, t = bus_time_fare(rstops, src_bus, src_metro, mps or 6)
                    steps.append({'mode':'bus','icon':'🚌','from':src_name,'to':src_metro,
                        'route_no':rno,'time':f'{t} mins','fare':f'₹{fare}','frequency':rfreq,
                        'detail':f'Take Bus {rno} from {src_name} to {src_metro} metro station'})
                    steps.append({'mode':'walk','icon':'🚶','from':src_metro,'to':src_metro,
                        'time':'3 mins','fare':'₹0','detail':f'Walk to {src_metro} Metro Station'})
                    total_time += t + 3; total_fare += fare
                elif not src_at_metro:
                    steps.append({'mode':'walk','icon':'🚶','from':src_name,'to':src_metro,
                        'time':'5 mins','fare':'₹0','detail':f'Walk to {src_metro} Metro Station'})
                    total_time += 5

                
                # Metro leg 1
                steps.append({'mode':'metro','icon':'🚇','from':src_metro,'to':interchange_name,
                    'line':leg1[2],'stops':l1_stops,'time':f'{l1_time} mins','fare':f'₹{l1_fare}',
                    'detail':f'Take {leg1[2]} from {src_metro} to {interchange_name} ({l1_stops} stops)'})

                # Interchange
                steps.append({'mode':'walk','icon':'🔄','from':interchange_name,'to':interchange_name,
                    'time':'5 mins','fare':'₹0','detail':f'Interchange at {interchange_name} — switch Metro line'})

                # Metro leg 2
                steps.append({'mode':'metro','icon':'🚇','from':interchange_name,'to':dst_metro,
                    'line':leg2[2],'stops':l2_stops,'time':f'{l2_time} mins','fare':f'₹{l2_fare}',
                    'detail':f'Take {leg2[2]} from {interchange_name} to {dst_metro} ({l2_stops} stops)'})

                # Bus from dst metro
                if metro_to_dst_bus:
                    rno, rname, rstops, rfreq, mps = metro_to_dst_bus
                    cnt, fare, t = bus_time_fare(rstops, dst_metro, dst_bus, mps or 6)
                    steps.append({'mode':'walk','icon':'🚶','from':dst_metro,'to':dst_metro,
                        'time':'3 mins','fare':'₹0','detail':f'Exit {dst_metro} Metro Station'})
                    steps.append({'mode':'bus','icon':'🚌','from':dst_metro,'to':dst_name,
                        'route_no':rno,'time':f'{t} mins','fare':f'₹{fare}','frequency':rfreq,
                        'detail':f'Take Bus {rno} from {dst_metro} to {dst_name}'})
                    total_time += t + 3; total_fare += fare
                elif not dst_at_metro:
                    steps.append({'mode':'walk','icon':'🚶','from':dst_metro,'to':dst_name,
                        'time':'5 mins','fare':'₹0','detail':f'Walk from {dst_metro} Metro to {dst_name}'})
                    total_time += 5

                routes.append({
                    'type': 'metro_interchange',
                    'label': '🚇 Metro via Alandur Interchange',
                    'steps': steps,
                    'total_time': f'{total_time} mins',
                    'total_fare': f'₹{total_fare}',
                    'summary': f'Metro via Alandur interchange to {dst_name}'
                })

        # ── OPTION B: Direct Bus ──────────────────────────────────
        bus_direct = get_bus(src_bus, dst_bus)
        if bus_direct:
            rno, rname, rstops, rfreq, mps = bus_direct
            cnt, fare, t = bus_time_fare(rstops, src_bus, dst_bus, mps or 6)
            routes.append({
                'type': 'bus_only',
                'label': f'🚌 Direct Bus {rno}',
                'steps': [
                    {'mode':'bus','icon':'🚌','from':src_name,'to':dst_name,
                     'route_no':rno,'route_name':rname,'stops':cnt,
                     'time':f'{t} mins','fare':f'₹{fare}','frequency':rfreq,
                     'detail':f'Take Bus {rno} from {src_bus} to {dst_bus} ({cnt} stops)'}
                ],
                'total_time': f'{t} mins',
                'total_fare': f'₹{fare}',
                'summary': f'Bus {rno} — {rname}'
            })

        # ── OPTION C: Bus to nearest metro hub + Bus ──────────────
        # Only if no metro route found
        if not routes or (routes and all(r['type'] == 'bus_only' for r in routes)):
            hub = 'Chennai Central'
            hub_bus_stop = 'Chennai Central'

            bus_to_hub = get_bus(src_bus, hub_bus_stop)
            bus_from_hub = get_bus(hub_bus_stop, dst_bus)

            if bus_to_hub and bus_from_hub:
                rno1, rname1, rstops1, rfreq1, mps1 = bus_to_hub
                cnt1, fare1, t1 = bus_time_fare(rstops1, src_bus, hub_bus_stop, mps1 or 6)
                rno2, rname2, rstops2, rfreq2, mps2 = bus_from_hub
                cnt2, fare2, t2 = bus_time_fare(rstops2, hub_bus_stop, dst_bus, mps2 or 6)

                routes.append({
                    'type': 'bus_hub',
                    'label': f'🚌 Bus via Chennai Central',
                    'steps': [
                        {'mode':'bus','icon':'🚌','from':src_name,'to':hub_bus_stop,
                         'route_no':rno1,'time':f'{t1} mins','fare':f'₹{fare1}','frequency':rfreq1,
                         'detail':f'Take Bus {rno1} from {src_bus} to {hub_bus_stop}'},
                        {'mode':'walk','icon':'🚶','from':hub_bus_stop,'to':hub_bus_stop,
                         'time':'5 mins','fare':'₹0','detail':f'Transfer at {hub_bus_stop}'},
                        {'mode':'bus','icon':'🚌','from':hub_bus_stop,'to':dst_name,
                         'route_no':rno2,'time':f'{t2} mins','fare':f'₹{fare2}','frequency':rfreq2,
                         'detail':f'Take Bus {rno2} from {hub_bus_stop} to {dst_bus}'},
                    ],
                    'total_time': f'{t1 + t2 + 5} mins',
                    'total_fare': f'₹{fare1 + fare2}',
                    'summary': f'Bus via Chennai Central'
                })

        # ── No route found ────────────────────────────────────────
        if not routes:
            routes.append({
                'type': 'suggestion',
                'label': '🚌 General Suggestion',
                'steps': [{'mode':'bus','icon':'🚌','from':src_name,'to':dst_name,
                            'detail':f'Board any bus from {src_bus} towards {dst_bus}. Ask conductor for best route.'}],
                'total_time': 'Varies',
                'total_fare': '₹10-50',
                'summary': f'Ask conductor for best route'
            })

        cur.close()
        conn.close()

        # ── AI recommendation ─────────────────────────────────────
        hour = datetime.now().hour
        routes, time_label, tip = get_smart_recommendation(hour, routes)

        # ── Live traffic check ────────────────────────────────────
        traffic_message = ''
        traffic_level = ''
        try:
            if src_lat and src_lon:
                traffic_url = (f'https://api.tomtom.com/traffic/services/4/flowSegmentData/relative/10/json'
                               f'?point={src_lat},{src_lon}&key={TOMTOM_KEY}')
                traffic_res = req.get(traffic_url, timeout=5)
                tdata = traffic_res.json()
                cur_speed = tdata['flowSegmentData']['currentSpeed']
                free_speed = tdata['flowSegmentData']['freeFlowSpeed']
                ratio = cur_speed / free_speed if free_speed > 0 else 1
                delay = int((1 - ratio) * 30)
                if ratio >= 0.85:
                    traffic_level = 'low'
                    traffic_message = '🟢 Traffic is clear! Bus will be on time.'
                elif ratio >= 0.6:
                    traffic_level = 'medium'
                    traffic_message = f'🟡 Moderate traffic. Expect ~{delay} min bus delay.'
                elif ratio >= 0.4:
                    traffic_level = 'high'
                    traffic_message = f'🔴 Heavy traffic! ~{delay} min bus delay. Metro faster.'
                else:
                    traffic_level = 'very_high'
                    traffic_message = f'🚨 Severe jam! {delay}+ min delay. Take Metro!'
        except:
            traffic_message = '🔵 Traffic data unavailable.'
            traffic_level = 'unknown'

        return jsonify({
            'success': True,
            'source': src_name,
            'destination': dst_name,
            'routes': routes,
            'time_label': time_label,
            'ai_tip': tip,
            'current_hour': hour,
            'traffic_message': traffic_message,
            'traffic_level': traffic_level
        })

    except Exception as e:
        import traceback
        traceback.print_exc()
        return jsonify({'success': False, 'message': str(e)}), 500



@app.route('/transport')
def transport():
    return render_template('transport.html')



# =========================
# ▶️ Run App
# =========================
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)