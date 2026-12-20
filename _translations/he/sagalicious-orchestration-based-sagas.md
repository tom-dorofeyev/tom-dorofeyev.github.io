---
layout: post
title: "Sagalicious — סאגות בתזמור מרכזי ב-TypeScript"
lang: he
post_slug: sagalicious-orchestration-based-sagas
---

לפני זמן מה בניתי ספריית קוד פתוח ועשיתי את הטעות הקלאסית של מפתחים:

**לא סיפרתי עליה לאף אחד.**

קוראים לה [**Sagalicious**](https://github.com/tom-dorofeyev/sagalicious). זו ספריית TypeScript קטנה לתהליכים שבהם כמה פעולות צריכות להצליח יחד, ואם משהו משתבש, צריך לפצות על פעולות שכבר בוצעו.

## התשלום עבר. המשלוח נכשל.

קחו למשל תהליך של הזמנה:

1. יוצרים את ההזמנה.
2. מחייבים את הלקוח.
3. משריינים פריטים מהמלאי.
4. שולחים את ההזמנה.

אם המשלוח נכשל, הלקוח כבר חויב והפריטים עדיין משוריינים. עצירת התהליך לא מבטלת את מה שכבר נעשה.

סאגה מצמידה לשלבים האלה פעולות פיצוי: לשחרר את הפריטים ששוריינו, להחזיר את התשלום ולבטל את ההזמנה. מתזמר מריץ את התהליך ומפעיל את פעולות הפיצוי במקרה של כשל.

אתם כותבים את הפעולות ואת פעולות הפיצוי שלהן. Sagalicious מתאמת מתי הן רצות.

![איור של Sagalicious המציג תהליך הזמנה מוצלח, ולצדו תהליך שבו המשלוח נכשל ופעולות הפיצוי משחררות את הפריטים ששוריינו, מחזירות את התשלום ומבטלות את ההזמנה.]({{ '/assets/images/sagalicious.jpg' | relative_url }})

## מצמידים לכל פעולה את פעולת הפיצוי שלה

התקינו את החבילה בפרויקט ה-Node.js שלכם:

```sh
npm install sagalicious
```

כשכבר יש הזמנה, התשלום, המלאי והמשלוח זקוקים כל אחד לנתונים אחרים. הגדירו DTO של פקודה לכל פעולה:

```typescript
import { createSaga, type Command } from 'sagalicious';
import { payments, inventory, shipping } from './order-services';

interface PaymentCommand extends Command {
  type: 'payment';
  data: {
    paymentId: string;
    customerId: string;
    amountCents: number;
    currency: string;
  };
}

interface InventoryCommand extends Command {
  type: 'inventory';
  data: {
    reservationId: string;
    items: { sku: string; quantity: number }[];
  };
}

interface ShippingCommand extends Command {
  type: 'shipping';
  data: {
    shipmentId: string;
    orderId: string;
    addressId: string;
  };
}
```

השדה `type` קובע איזה מטפל (handler) יופעל. השדה `data` הוא חלק מהמבנה שבחרנו ל-DTO, ולא שדה ש-Sagalicious דורשת. הספרייה מעבירה למטפל את אובייקט הפקודה כפי שהוא.

עכשיו רשמו את המטפלים באמצעות [הממשק הפונקציונלי](https://github.com/tom-dorofeyev/sagalicious#quick-start):

```typescript
const checkout = createSaga()
  .handler<PaymentCommand>('payment', {
    execute: async ({ data }) => {
      await payments.charge(data);
    },
    rollback: async ({ data }) => {
      await payments.refund(data.paymentId);
    },
  })
  .handler<InventoryCommand>('inventory', {
    execute: async ({ data }) => {
      await inventory.reserve(data);
    },
    rollback: async ({ data }) => {
      await inventory.release(data.reservationId);
    },
  })
  .handler<ShippingCommand>('shipping', {
    execute: async ({ data }) => {
      await shipping.createShipment(data);
    },
    rollback: async ({ data }) => {
      await shipping.cancel(data.shipmentId);
    },
  })
  .build();
```

כל מטפל מקבל את הנתונים הדרושים כדי לבצע את הפעולה שלו ולבטל אותה אם משהו משתבש. שירותי התשלום, המלאי והמשלוח הם דוגמאות. החליפו אותם בקוד של האפליקציה שלכם.

## מריצים את התהליך

בנו רשימה של אובייקטי ה-DTO לפי סדר הביצוע:

```typescript
type CheckoutCommand =
  | PaymentCommand
  | InventoryCommand
  | ShippingCommand;

const commands: CheckoutCommand[] = [
  {
    type: 'payment',
    data: {
      paymentId: 'pay-123',
      customerId: 'customer-456',
      amountCents: 4999,
      currency: 'USD',
    },
  },
  {
    type: 'inventory',
    data: {
      reservationId: 'reservation-123',
      items: [{ sku: 'keyboard-01', quantity: 1 }],
    },
  },
  {
    type: 'shipping',
    data: {
      shipmentId: 'shipment-123',
      orderId: 'order-123',
      addressId: 'address-789',
    },
  },
];

try {
  const transaction = await checkout.execute(commands);
  console.log(transaction.status); // COMPLETED
} catch (error) {
  console.error('Checkout failed:', error);
}
```

אם הזמנת המשלוח נכשלת, Sagalicious מבטלת את השלבים שהושלמו בסדר הפוך: קודם משחררים את הפריטים ששוריינו, ואז מחזירים את התשלום. היא מדלגת על שלב המשלוח שנכשל ועל כל שלב שעוד לא התחיל. השגיאה המקורית מגיעה אז לבלוק `catch`.

לצורך התאוששות מכשל אפשר להגדיר [מאגר טרנזקציות](https://github.com/tom-dorofeyev/sagalicious#persistence) שמגובה במסד הנתונים שלכם. הוא שומר את תהליך העבודה ואת הסטטוס שלו. אם פעולת פיצוי נכשלת, שאר פעולות הפיצוי נעצרות והטרנזקציה נשארת במצב המתנה. כך יש לאפליקציה רשומה שאפשר להיעזר בה כדי לחקור את הכשל ולהתאושש ממנו. המאגר מספק בסיס להתאוששות. הטיפול בניסיונות חוזרים והשבת העקביות עדיין באחריות האפליקציה.

## סוף סוף משתף

מילה טובה לאחי, [אנטון דורופייב](https://www.linkedin.com/in/anton-dor5/): המאמר שלו על טרנזקציות עם פרוטוקול התחייבות דו-שלבי (two-phase commit) ב-MongoDB, באתר [coding4dummies.net](https://coding4dummies.net/), היה אחד הדברים שנתנו לי השראה לבנות את הספרייה מלכתחילה.

אולי אף אחד לא צריך אותה. אולי כמה אנשים כן.

כך או כך, כנראה הייתי צריך לשתף אותה עוד קודם. 😄

אם יש לכם תהליך עם פעולות שדורשות פיצוי, [התקינו את Sagalicious](https://www.npmjs.com/package/sagalicious) ונסו לחבר כמה מטפלים. [קוד המקור ותיעוד ה-API נמצאים ב-GitHub](https://github.com/tom-dorofeyev/sagalicious).
